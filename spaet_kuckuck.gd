extends "res://spaet_ding.gd"
## zonen183, Zone 12: die Große Kuckucksuhr. Pendel (ein Sägeblatt), Zahnräder und Zeiger laufen immer, die Zeiger zeigen die Spielzeit.
## Zieht zusammen zwölfmal am Seil: die Zapfen wandern hoch, dann kommt der Kuckuck heraus, und unten dreht sich die Scheibe mit den
## geschnitzten Holzfällern. Wer darauf steht, fährt mit. Alle sechs Spielstunden ruft er auch von selbst einmal.
## Der Host zählt die Züge, das Schauspiel (t) läuft auf allen Rechnern gleich.

const KGLB := "res://models/kuckuck.glb"
const ZUEGE := 12
const DAUER := 27.0
const LOHN_AB := 22.0
const GRIFF := Vector3(0, 1.7, -2.2)
const RING := [3.2, 6.7]       # innen und außen, gleich wie in art/kuckuck.py
const DREHT := [1.0, 24.0]
const TEMPO := 0.62            # Drehung der Scheibe je Sekunde
const UNTEN := 3.4
const OBEN := 10.4
const RUF_KURZ := 7.0
const LEUTE := [["Saeger", 45.0], ["Traeger", 135.0], ["Baer", 225.0], ["Hacker", 315.0]]

var zug := 0                   # Züge am Seil
var t := -1.0                  # Schauspiel läuft seit ... Sekunden
var ruf := -1.0                # kurzer Ruf von selbst
var sechstel := -1
var belohnt := false
var letzter := {}              # Host: peer -> ms
var gezogen := 0.0             # Seil federt nach
var hoch := 0.0                # gezeigte Höhe der Zapfen 0..1
var dreh := 0.0
var halt := false              # nur für Bilder
var scheibe: Node3D
var pendel: Node3D
var zeiger: Array = []
var tueren: Array = []
var kuckuck: Node3D
var fluegel: Array = []
var schnabel: Node3D
var raeder: Array = []
var zapfen: Array = []
var seil: Node3D
var saege: Node3D
var hackarm: Node3D
var leute: Array = []
var gerufen := -1
var tack := 0


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(KGLB, mesh, pos, ry, eltern)


func bauen() -> void:
	if not headless and not main.sfx.has("kuckuck"):
		main.sfx["kuckuck"] = main._wav(main.zonen._ton(22050, 0.95, func(s): return (sin(TAU * (622.0 if s < 0.34 else 494.0) * s) + 0.25 * sin(TAU * (1244.0 if s < 0.34 else 988.0) * s)) * minf(1.0, s * 40.0) * (clampf((0.3 - s) * 14.0, 0.0, 1.0) if s < 0.34 else minf(1.0, (s - 0.34) * 40.0) * clampf((0.9 - s) * 5.0, 0.0, 1.0)) * 0.34), 22050)
	_ding("Uhr").visibility_range_end = 420.0
	scheibe = _ding("Scheibe")
	scheibe.rotation.y = dreh
	leute = []
	for l in LEUTE:
		var f := _ding(l[0], P(l[1], 5.0, 0.3), -deg_to_rad(l[1]), scheibe)
		f.scale = Vector3.ONE * 1.3
		leute.append(f)
		kiste(Vector3(3.6 if l[0] == "Saeger" else 1.4, 2.6, 2.4), P(l[1], 5.0, 1.6), scheibe, Vector3(0, -deg_to_rad(l[1]), 0))
	saege = _ding("Blattsaege", Vector3(0, 1.0, 0), 0.0, leute[0])
	hackarm = _ding("HackArm", Vector3(0, 1.25, 0.75), 0.0, leute[3])
	pendel = _ding("Pendel", Vector3(0, 15.9, -0.6))
	pendel.visibility_range_end = 420.0
	zeiger = [_ding("ZeigerS", Vector3(0, 19.2, -2.85)), _ding("ZeigerM", Vector3(0, 19.2, -2.97))]
	tueren = [_ding("Tuer", Vector3(-1.2, 23.35, -2.75)), _ding("Tuer", Vector3(1.2, 23.35, -2.75))]
	kuckuck = _ding("Kuckuck")
	schnabel = _ding("Schnabel", Vector3(0, 1.25, -1.62), 0.0, kuckuck)
	fluegel = []
	for s in [1.0, -1.0]:
		var g := Node3D.new()
		g.scale.x = s
		kuckuck.add_child(g)
		fluegel.append(_ding("Fluegel", Vector3(0.7, 0.4, -0.3), 0.0, g))
	raeder = [_ding("Rad", Vector3(4.25, 18.2, -1.2)), _ding("Rad", Vector3(4.25, 20.0, 0.65))]
	zapfen = [_ding("Gewicht", Vector3(-2.95, UNTEN, -1.7)), _ding("Gewicht", Vector3(2.95, OBEN, -1.7))]
	seil = _ding("Seil", GRIFF)
	for m in zeiger + tueren + zapfen + [kuckuck, seil] + fluegel:
		m.visibility_range_end = 260.0
	rohr(3.2, 0.3, Vector3.ZERO)
	rohr(6.7, 0.28, Vector3.ZERO)
	rohr(1.7, 15.0, Vector3(0, 0, 2.3))
	licht(Vector3(0, 18.0, -6.5), Color(1.0, 0.82, 0.5), 11.0, 2.2)
	licht(Vector3(-3, 3.2, -5.0), Color(1.0, 0.78, 0.45), 9.0, 1.6)
	hoch = _soll()
	_stellen()


func _soll() -> float:
	return 1.0 - clampf(t / DREHT[1], 0.0, 1.0) if t >= 0.0 else float(zug) / ZUEGE


## wie weit ist der Vogel draußen (0..1), gleiche Kurve für Schauspiel und kurzen Ruf
static func draussen_bei(s: float, ende: float) -> float:
	return smoothstep(2.0, 3.2, s) * (1.0 - smoothstep(ende - 2.4, ende - 1.2, s)) if s >= 0.0 else 0.0


## zu diesen Sekunden ruft er
static func rufe(kurz: bool) -> Array:
	return [3.6] if kurz else [4.0, 6.0, 8.0, 14.0, 16.0, 18.0]


func _stellen() -> void:
	var tag: float = main.day_time
	zeiger[0].rotation.z = fposmod(tag * 2.0, 1.0) * TAU
	zeiger[1].rotation.z = fposmod(tag * 24.0, 1.0) * TAU
	pendel.rotation.z = 0.17 * sin(uhr * 2.2)
	raeder[0].rotation.x = uhr * 0.5
	raeder[1].rotation.x = -uhr * 0.5 + 0.26
	zapfen[0].position.y = lerpf(UNTEN, OBEN, hoch) + 0.03 * sin(uhr * 2.2)
	zapfen[1].position.y = lerpf(OBEN, UNTEN, hoch)
	seil.position.y = GRIFF.y - 0.55 * gezogen
	var kurz := t < 0.0
	var s := ruf if kurz else t
	var ende := RUF_KURZ if kurz else DAUER
	var aus := draussen_bei(s, ende)
	var tuer := smoothstep(0.6, 2.0, s) * (1.0 - smoothstep(ende - 1.2, ende - 0.2, s)) if s >= 0.0 else 0.0
	tueren[0].rotation.y = 2.0 * tuer
	tueren[1].basis = Basis(Vector3.UP, -2.0 * tuer) * Basis.from_scale(Vector3(-1, 1, 1))
	kuckuck.visible = tuer > 0.02
	kuckuck.position = Vector3(0, 23.4, lerpf(0.0, -4.2, aus))
	var auf := 0.0
	for r in rufe(kurz):
		if s >= r and s < r + 0.95:
			auf = absf(sin((s - r) / 0.95 * TAU))
	schnabel.rotation.x = -0.6 * auf
	kuckuck.rotation.x = 0.14 * auf
	for f in fluegel:
		f.rotation.z = (0.35 + 0.5 * sin(uhr * 9.0) * aus if s >= 0.0 else 0.0)
	var arbeit := t >= DREHT[0] and t < DREHT[1]
	saege.position.x = 0.3 * sin(t * 6.0) if arbeit else 0.0
	hackarm.rotation.x = lerpf(-0.35, 1.5, pow(absf(sin(t * 2.6)), 0.7)) if arbeit else 0.9
	leute[1].position.y = 0.3 + (0.12 * absf(sin(t * 5.0)) if arbeit else 0.0)
	leute[2].rotation.z = 0.12 * sin(t * 5.0) if arbeit else 0.0


func lauf(delta: float) -> void:
	if halt:
		return
	if ruf >= 0.0:
		ruf += delta
		if ruf > RUF_KURZ:
			ruf = -1.0
	var jetzt := int(float(main.day_time) * 4.0)
	if jetzt != sechstel:
		if sechstel >= 0 and t < 0.0:
			ruf = 0.0
			gerufen = -1
		sechstel = jetzt
	if t < 0.0:
		return
	t += delta
	dreh = fposmod(dreh + tempo(t) * delta, TAU)  # hier und nicht in physik: der Host rechnet auch mit, wenn er weit weg ist
	if t >= LOHN_AB and not belohnt:
		belohnt = true
		if multiplayer.is_server():
			for p in main.players_node.get_children():
				var l := hier(p.global_position)
				if absf(l.y) < 3.0 and Vector2(l.x, l.z).length() < float(RING[1]) + 0.4 and not sp.lohn(p.peer_id, z, 8.0, "harz", 1, 1, "Der Kuckuck verbeugt sich vor euch."):
					main._tell(p.peer_id, "Der Kuckuck verbeugt sich. Eine Belohnung gibt es nach der Nacht im Camp wieder.")
	if t > DAUER:
		t = -1.0
		zug = 0


## so schnell dreht die Scheibe gerade
static func tempo(s: float) -> float:
	return TEMPO * smoothstep(DREHT[0], DREHT[0] + 3.0, s) * (1.0 - smoothstep(DREHT[1] - 3.0, DREHT[1], s)) if s >= 0.0 else 0.0


func physik(_delta: float) -> void:
	if halt or is_equal_approx(scheibe.rotation.y, dreh):
		return
	var alt := scheibe.global_transform
	scheibe.rotation.y = dreh
	mitnehmen(alt, scheibe.global_transform, AABB(Vector3(-RING[1], 0.2, -RING[1]), Vector3(RING[1] * 2.0, 3.0, RING[1] * 2.0)))


func nah(delta: float) -> void:
	gezogen = move_toward(gezogen, 0.0, delta * 3.0)
	hoch = move_toward(hoch, _soll(), delta * 0.5)
	_stellen()
	var h := int(uhr * 2.2 / PI)
	if h != tack:
		tack = h
		ton("klack", welt(Vector3(0, 14, -0.6)), -8.0 if t < 0.0 else -4.0, 0.55 if h % 2 else 0.62)
	var s := ruf if t < 0.0 else t
	var liste := rufe(t < 0.0)
	for i in liste.size():
		if i > gerufen and s >= float(liste[i]):
			gerufen = i
			ton("kuckuck", welt(Vector3(0, 23.4, -4.2)), 8.0)


func bitte(p: int, was: String, _i: int) -> void:
	if was != "zug" or t >= 0.0 or not bei(p, welt(GRIFF), 5.0) or Time.get_ticks_msec() < int(letzter.get(p, 0)):
		return
	letzter[p] = Time.get_ticks_msec() + 330
	sp.fx.rpc(z, "zug", [zug + 1])
	if zug >= ZUEGE:
		sp.fx.rpc(z, "los", [])


func fx(was: String, d: Array) -> void:
	match was:
		"zug":
			zug = int(d[0])
			gezogen = 1.0
			ton("klack", welt(GRIFF), 3.0, 0.7 + 0.04 * zug)
		"los":
			t = 0.0
			ruf = -1.0
			gerufen = -1
			belohnt = false
			ton("glocke", welt(Vector3(0, 13, -2)), 4.0, 0.7)
			ton("rumpel", welt(Vector3.ZERO), -4.0, 1.4)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 40.0:
				main.notify_local("Die große Uhr ist aufgezogen. Stellt euch auf die Scheibe!")


func stand() -> Array:
	return [zug, t, dreh] if zug > 0 or t >= 0.0 or dreh > 0.0 else []


func setze(d: Array) -> void:
	zug = int(d[0])
	if absf(t - float(d[1])) > 0.6:  # später dazugekommen
		if t < 0.0:
			gerufen = rufe(false).filter(func(r): return r <= float(d[1])).size() - 1
			belohnt = true
		t = float(d[1])
	if absf(angle_difference(dreh, float(d[2]))) > 0.5:
		dreh = float(d[2])
		if node:
			scheibe.rotation.y = dreh


func target() -> Array:
	return ["zug"] if t < 0.0 and schaut(welt(GRIFF), 3.4, 0.7) else []


func prompt(_t: Array) -> String:
	return tr("[E] Am Seil ziehen (%d von %d)") % [zug, ZUEGE]


func use(_t: Array) -> void:
	sp.req.rpc_id(1, z, "zug", 0)


func selbsttest() -> Array:
	var f := []
	bitte(1, "zug", 0)  # zu weit weg: zählt nicht
	if zug != 0 or t >= 0.0:
		f.append("kuckuck zieht von selbst")
	if draussen_bei(0.0, DAUER) > 0.0 or draussen_bei(10.0, DAUER) < 1.0 or draussen_bei(DAUER, DAUER) > 0.0 or draussen_bei(4.0, RUF_KURZ) < 1.0:
		f.append("kuckuck vogel")
	if float(rufe(false)[-1]) > DAUER - 3.4 or float(rufe(true)[-1]) + 0.95 > RUF_KURZ - 2.4:
		f.append("kuckuck ruft drinnen")
	fx("zug", [ZUEGE])
	fx("los", [])
	belohnt = true
	var vor := dreh
	lauf(4.0)
	if is_equal_approx(vor, dreh):
		f.append("kuckuck scheibe steht, wenn der Host weit weg ist")
	for i in 300:
		lauf(0.1)
		if node and t >= 0.0:
			physik(0.1)
			nah(0.1)
	if t >= 0.0 or zug != 0 or is_equal_approx(vor, dreh):
		f.append("kuckuck schauspiel endet nicht")
	fx("zug", [0])
	return f


func bilder() -> Array:
	var bei_t := func(s: float):
		halt = true
		t = s
		zug = ZUEGE
		hoch = _soll()
		dreh = 0.5 if s > 0.0 else 0.0
		scheibe.rotation.y = dreh
	return [
		["", 0.42, P(-14, 14.2, 0.4), Vector3(0, 10, 0), 0.72, bei_t.bind(10.3)],
		["_seil", 0.42, P(14, 7.6, 0.6), Vector3(0, 3.0, -1.0), 0.1, bei_t.bind(-1.0)],
		["_scheibe", 0.42, P(-52, 10.5, 1.2), Vector3(0, 1.6, 0), 0.02, bei_t.bind(10.3)],
		["_n", 0.0, P(12, 14.2, 0.4), Vector3(0, 11, 0), 0.75, bei_t.bind(4.2)],
	]
