extends "res://spaet_ding.gd"
## zonen183, Zone 16: das Geysir-Floß. Ein Floß aus Glutholz liegt auf einem Krater. Wer Scheite in den Ofen legt, treibt die Druckuhr hoch.
## Ist sie im roten Feld, pfeift der Geysir, und kurz darauf hebt eine Wassersäule das Floß samt allen, die darauf stehen, über die Kronen.
## Oben kann man die Dampfpfeife ziehen, dann hüpft das Floß. Danach sinkt es sanft zurück. Zwischendurch faucht er nur ein wenig.
## Der Host zählt die Scheite, der Ausbruch (t) läuft auf allen Rechnern gleich (hoehe). Niemand kann herunterfallen, vorne geht ein Riegel zu.

const YGLB := "res://models/geysir.glb"
const SCHEITE := 10
const UNTEN := 1.02            # Deck liegt am Kraterrand
const OBEN := 30.0
const WARNT := 6.0             # so lange pfeift er vorher
const STEIGT := 5.0
const BLEIBT := 18.0
const SINKT := 8.0
const DAUER := WARNT + STEIGT + BLEIBT + SINKT
const RAND := 2.9
const PFEIFE := Vector3(0, 1.5, -0.74)   # auf dem Floß
const HUPF := 1.8

var druck := 0
var t := -1.0
var hupf := -1.0               # Sekunden seit der Dampfpfeife
var belohnt := false
var letzter := {}
var halt := false
var nadel := 0.0
var glut := 0.0
var wurf := -1.0
var gepfiffen := false
var floss: Node3D
var riegel: Node3D
var saeule: Node3D
var schaum: Array = []
var zeiger: Node3D
var ofen: Node3D
var scheit: Node3D
var gitter: CollisionShape3D
var becken: CollisionShape3D
var dampf: CPUParticles3D
var gischt: CPUParticles3D
var rauch: CPUParticles3D


static func ofen_ort() -> Vector3:
	return P(-62.0, 8.3)


static func maul() -> Vector3:
	return ofen_ort() + Basis(Vector3.UP, deg_to_rad(20.0)) * Vector3(0, 1.0, -1.5)


## Höhe des Decks zur Sekunde s
static func hoehe(s: float) -> float:
	if s < WARNT:
		return UNTEN
	if s < WARNT + STEIGT:
		return lerpf(UNTEN, OBEN, smoothstep(0.0, 1.0, (s - WARNT) / STEIGT))
	if s < WARNT + STEIGT + BLEIBT:
		var h := s - WARNT - STEIGT
		return OBEN + 0.45 * sin(h * 1.7) * smoothstep(0.0, 2.0, h) * smoothstep(BLEIBT, BLEIBT - 2.0, h)
	return lerpf(OBEN, UNTEN, smoothstep(0.0, 1.0, minf(1.0, (s - DAUER + SINKT) / SINKT)))


func oben() -> bool:
	return t >= WARNT + STEIGT and t < WARNT + STEIGT + BLEIBT


func _deck() -> float:
	if t < 0.0:  # er faucht nur: alle neun Sekunden hebt sich das Floß ein Stück
		return UNTEN + 0.35 * pow(maxf(0.0, sin(uhr * TAU / 9.0)), 6.0) * (0.4 + 0.6 * druck / float(SCHEITE))
	return hoehe(t) + (2.4 * sin(PI * clampf(hupf / HUPF, 0.0, 1.0)) if hupf >= 0.0 and oben() else 0.0)


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(YGLB, mesh, pos, ry, eltern)


func bauen() -> void:
	_ding("Krater")
	saeule = _ding("Saeule", Vector3(0, 0.5, 0))
	schaum = [_ding("Schaum", Vector3(0, 0.7, 0)), _ding("Schaum")]
	floss = _ding("Floss", Vector3(0, UNTEN, 0))
	riegel = _ding("Riegel", Vector3(-1.36, 0.75, -2.36), 0.0, floss)
	for m in [saeule, schaum[1], floss]:
		m.visibility_range_end = 420.0
	ofen = _ding("Ofen", ofen_ort(), deg_to_rad(20.0))
	scheit = _ding("Scheit")
	var u := _ding("Druckuhr", P(48.0, 7.6), deg_to_rad(-20.0))
	zeiger = _ding("Zeiger", Vector3(0, 3.2, 0), 0.0, u)
	# Festes: der Hang als Stufenring, die Rampe, das Floß mit Geländer
	for i in range(1, 12):
		kiste(Vector3(2.4, 1.0, 1.6), P(i * 30.0, 4.0, 0.5), null, Vector3(0, -deg_to_rad(i * 30.0), 0))
		kiste(Vector3(3.0, 0.5, 1.2), P(i * 30.0, 5.3, 0.25), null, Vector3(0, -deg_to_rad(i * 30.0), 0))
	kiste(Vector3(2.5, 0.2, 4.1), Vector3(0, 0.47, -5.55), null, Vector3(0.25, 0, 0))
	kiste(Vector3(2.5, 0.3, 0.9), Vector3(0, 0.87, -3.4))
	for s in [-1.0, 1.0]:
		kiste(Vector3(0.15, 1.6, 3.8), Vector3(1.45 * s, 1.2, -5.5))
	becken = rohr(3.2, 0.9, Vector3.ZERO)
	rohr(RAND, 0.5, Vector3(0, -0.5, 0), floss)
	rohr(0.2, 2.6, Vector3.ZERO, floss)
	for i in range(1, 12):
		kiste(Vector3(1.5, 1.3, 0.14), P(i * 30.0, 2.78, 0.65), floss, Vector3(0, -deg_to_rad(i * 30.0), 0))
	gitter = kiste(Vector3(1.5, 2.2, 0.14), Vector3(0, 1.1, -2.78), floss)
	rohr(1.5, 3.0, ofen_ort())
	rohr(0.45, 3.5, P(48.0, 7.6))
	for i in range(2, 14):
		rohr(0.95, 2.6, P(38.0 + i * 19.0, 8.1))
	dampf = staub(Vector3(0, 1.4, 0), Color(0.96, 0.97, 1.0), 26, 5.5, Vector3(0, 4.2, 0), 1.2, 0.9, -0.3)
	dampf.visibility_range_end = 420.0
	var kleiner := Curve.new()
	kleiner.add_point(Vector2(0, 0.35))
	kleiner.add_point(Vector2(0.4, 1.0))
	kleiner.add_point(Vector2(1, 0.0))
	dampf.scale_amount_curve = kleiner
	gischt = staub(Vector3(0, -0.6, 0), Color(0.75, 0.95, 1.0), 60, 1.6, Vector3(0, 3.0, 0), 2.6, 0.22, 9.0, floss)
	gischt.spread = 80.0
	gischt.emitting = false
	gischt.visibility_range_end = 420.0
	rauch = staub(Vector3(0, 4.3, 0.1), Color(0.42, 0.38, 0.38), 12, 2.6, Vector3(0, 1.8, 0), 0.25, 0.32, -0.4, ofen)
	licht(maul() + Vector3(0, 0.2, -1.0), Color(1.0, 0.55, 0.2), 9.0, 2.4, true)
	licht(Vector3(0, 1.4, 2.0), Color(1.0, 0.5, 0.25), 11.0, 1.6)
	nadel = float(druck) / SCHEITE
	_stellen()


func _stellen() -> void:
	var d := _deck()
	var beben := 0.035 if t >= 0.0 and t < WARNT else 0.0
	floss.position = Vector3(beben * sin(uhr * 47.0), d + beben * sin(uhr * 61.0), beben * sin(uhr * 53.0))
	var spritzt := t >= WARNT - 0.6
	saeule.visible = spritzt
	saeule.scale = Vector3(1.0 + 0.05 * sin(uhr * 9.0), maxf(0.1, d - 1.1), 1.0 + 0.05 * cos(uhr * 9.0))
	saeule.rotation.y = -uhr * 3.2
	for i in 2:
		schaum[i].visible = spritzt
		schaum[i].rotation.y = uhr * (2.2 if i == 0 else -2.8)
	schaum[1].position.y = d - 0.95 + 0.12 * sin(uhr * 11.0)
	riegel.rotation.z = lerpf(1.45, 0.0, clampf(t - WARNT + 2.2, 0.0, 1.0)) if t >= 0.0 and t < DAUER - 0.7 else 1.45
	gitter.disabled = not (t > WARNT - 1.2 and t < DAUER - 0.7)
	becken.disabled = false
	zeiger.rotation.z = lerpf(2.2, -2.2, clampf(nadel + 0.02 * sin(uhr * 13.0), 0.0, 1.0)) * -1.0
	scheit.visible = wurf >= 0.0
	if wurf >= 0.0:
		var k := wurf / 0.45
		scheit.position = (maul() + Vector3(0, 0.4, -2.2)).lerp(maul(), k) + Vector3(0, sin(PI * k) * 0.8, 0)
		scheit.rotation = Vector3(k * 7.0, deg_to_rad(20.0), 0)


func zeigen() -> void:
	an(rauch, druck > 0 or t >= 0.0)
	an(gischt, t >= WARNT - 0.6 and t < DAUER - 0.5)


func lauf(delta: float) -> void:
	if halt:
		return
	if wurf >= 0.0:
		wurf += delta
		if wurf > 0.45:
			wurf = -1.0
	if hupf >= 0.0:
		hupf += delta
		if hupf > HUPF:
			hupf = -1.0
	if t < 0.0:
		return
	t += delta
	if t >= WARNT + STEIGT + BLEIBT - 3.0 and not belohnt:
		belohnt = true
		if multiplayer.is_server():
			for p in main.players_node.get_children():
				if auf_floss(p.global_position) and not sp.lohn(p.peer_id, z, 8.0, "harz", 1, 1, "Was für eine Aussicht! Der Geysir schnauft zufrieden."):
					main._tell(p.peer_id, "Was für eine Aussicht! Eine Belohnung gibt es nach der Nacht im Camp wieder.")
	if t > DAUER:
		t = -1.0
		druck = 0


func auf_floss(p: Vector3) -> bool:
	var l := hier(p)
	return Vector2(l.x, l.z).length() < RAND + 0.3 and absf(l.y - _deck()) < 4.0


func physik(_delta: float) -> void:
	var alt := floss.global_transform
	_stellen()
	mitnehmen(alt, floss.global_transform, AABB(Vector3(-RAND, -0.3, -RAND), Vector3(RAND * 2.0, 3.2, RAND * 2.0)))
	var lp = main.local_player
	if t >= WARNT - 0.5 and lp and lp.ride_t < 0.0:  # wer noch im Becken steht, wird sanft an den Rand geschoben
		var l := hier(lp.global_position)
		var w := Vector3(l.x, 0, l.z)
		if w.length() < 3.4 and l.y < floss.position.y - 0.6 and l.y < 4.0:
			lp.push = xf().basis * (w.normalized() if w.length() > 0.1 else Vector3.FORWARD) * 9.0


func nah(delta: float) -> void:
	nadel = move_toward(nadel, 1.0 if t >= 0.0 and t < WARNT + STEIGT + BLEIBT else float(druck) / SCHEITE if t < 0.0 else 0.0, delta * 0.5)
	if t >= WARNT and not gepfiffen:
		gepfiffen = true
		ton("rumpel", welt(Vector3.ZERO), 7.0, 0.8)
		ton("dampf", welt(Vector3.ZERO), 6.0, 0.6)
		if not headless:
			main._shake_near(mitte(), 0.4, 45.0)
			for i in 6:
				main.chips(welt(P(i * 60.0, 2.6, 1.2)), Color(0.8, 0.97, 1.0), 18)


func bitte(p: int, was: String, _i: int) -> void:
	if was == "scheit" and t < 0.0 and bei(p, welt(maul()), 5.5) and Time.get_ticks_msec() >= int(letzter.get(p, 0)):
		letzter[p] = Time.get_ticks_msec() + 420
		sp.fx.rpc(z, "scheit", [druck + 1])
		if druck >= SCHEITE:
			sp.fx.rpc(z, "los", [])
	elif was == "pfeife" and oben() and hupf < 0.0 and main._player(p) and auf_floss(main._player(p).global_position):
		sp.fx.rpc(z, "pfeife", [])


func fx(was: String, d: Array) -> void:
	match was:
		"scheit":
			druck = int(d[0])
			wurf = 0.0
			ton("klack", welt(maul()), 0.0, 0.8)
			ton("zisch", welt(maul()), -6.0, 0.7 + 0.05 * druck)
			if not headless:
				main.chips(welt(maul()), Color(1.0, 0.6, 0.2), 8)
		"los":
			t = 0.0
			hupf = -1.0
			belohnt = false
			gepfiffen = false
			ton("sz_horn", welt(Vector3(0, 3, 0)), 6.0, 2.4)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 40.0:
				main.notify_local("Der Geysir pfeift! Schnell aufs Floß!")
		"pfeife":
			hupf = 0.0
			ton("sz_horn", floss.global_position if node else mitte(), 6.0, 1.9)


func stand() -> Array:
	return [druck, t] if druck > 0 or t >= 0.0 else []


func setze(d: Array) -> void:
	druck = int(d[0])
	if absf(t - float(d[1])) > 0.6:
		if t < 0.0:
			belohnt = true
			gepfiffen = float(d[1]) > WARNT + 1.0
		t = float(d[1])


func target() -> Array:
	if t < 0.0 and schaut(welt(maul()), 4.0, 0.7):
		return ["scheit"]
	if oben() and hupf < 0.0 and auf_floss(main.local_player.global_position) and schaut(floss.global_transform * PFEIFE, 3.4, 0.6):
		return ["pfeife"]
	return []


func prompt(p: Array) -> String:
	return "[E] Dampfpfeife ziehen" if p[0] == "pfeife" else tr("[E] Scheit in den Ofen legen (%d von %d)") % [druck, SCHEITE]


func use(p: Array) -> void:
	sp.req.rpc_id(1, z, p[0], 0)


func selbsttest() -> Array:
	var f := []
	var alt := hoehe(0.0)
	for i in range(1, int(DAUER * 60.0) + 2):  # die Höhe springt nie und bleibt über den Kronen
		var h := hoehe(i / 60.0)
		if absf(h - alt) > 0.2:
			f.append("geysir springt bei %.1f" % (i / 60.0))
			break
		alt = h
	if absf(alt - UNTEN) > 0.05 or hoehe(WARNT + STEIGT + 5.0) < OBEN - 1.0:
		f.append("geysir höhe %.1f" % alt)
	bitte(1, "scheit", 0)  # zu weit weg: zählt nicht
	bitte(1, "pfeife", 0)
	if druck != 0 or hupf >= 0.0 or gitter.disabled == false:
		f.append("geysir von selbst")
	fx("scheit", [SCHEITE])
	fx("los", [])
	belohnt = true
	var zu := false
	for i in int(DAUER * 10.0) + 10:
		lauf(0.1)
		physik(0.1)
		if t > WARNT and t < DAUER - 1.0 and gitter.disabled:
			zu = true
	if zu:
		f.append("geysir riegel offen")
	if t >= 0.0 or druck != 0 or absf(floss.position.y - UNTEN) > 0.5:
		f.append("geysir endet nicht")
	return f


func bilder() -> Array:
	var bei_t := func(s: float, n: int):
		halt = true
		t = s
		druck = n
		nadel = 1.0 if s >= 0.0 else float(n) / SCHEITE
	return [
		["", 0.42, P(-10, 13.6, 0.4), Vector3(0, 2.2, 0), 0.02, bei_t.bind(-1.0, 6)],
		["_hoch", 0.42, P(12, 15.5, 0.4), Vector3(0, 12, 0), 0.72, bei_t.bind(WARNT + STEIGT + 4.0, SCHEITE)],
		["_steigt", 0.42, P(-22, 14.6, 0.4), Vector3(0, 6, 0), 0.26, bei_t.bind(WARNT + STEIGT * 0.36, SCHEITE)],
		["_oben", 0.42, Vector3(0.6, OBEN + 0.2, 1.9), Vector3(0, OBEN, -20), -0.16, func():
			bei_t.call(WARNT + STEIGT + 4.0, SCHEITE)
			main.local_player.global_position = welt(Vector3(0.6, _deck() + 0.1, 1.9)), 1],
		["_n", 0.0, P(-14, 14.0, 0.4), Vector3(0, 5, 0), 0.2, bei_t.bind(WARNT + STEIGT * 0.32, SCHEITE)],
	]
