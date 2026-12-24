extends "res://herz.gd"
## Zone 22, Kapitel 5: der Wurzelturm schläft. Unten schöpft man ein Licht und trägt es über die Baumpilze zu drei Schalen.
## Unterwegs wird es kleiner. Geht es aus, holt man sich unten ein neues. Ganz oben ist die Herzkammer, und man sieht den Mega-Baum.

const STUFEN := 16           # gleiche Zahlen wie in art/megawurzel.py
const HS := 0.78
const WS := 34.0
const RS := 3.55
const OBEN := 13.3
const BRUNNEN := Vector3(-4.6, 0, -5.8)
const DAUER := 48.0
const SCHALE_AB := [5, 10, -1]   # auf welcher Stufe, -1 = ganz oben

var adern: Array = []
var flammen: Array = []
var licht_rest := {}         # Host: Spieler -> Sekunden
var traegt := {}             # alle: Spieler -> Sekunden
var glut_n := {}             # Spieler -> Modell


func teile_zahl() -> int:
	return 3


func aufgabe() -> String:
	return "Ein Wurzelturm ist dunkel. Schöpf unten ein Licht und trag es zu den drei Schalen, bevor es ausgeht."


func stufe(i: int) -> Vector3:
	return P(i * WS, RS + 0.36 * maxi(0, i - 11), (i + 1) * HS)


func schale(i: int) -> Vector3:
	var s: int = SCHALE_AB[i]
	return Vector3(1.9, OBEN, -1.2) if s < 0 else P(s * WS, 2.75, (s + 1) * HS)


func bauen() -> void:
	glut_n = {}  # die alten hingen am abgebauten Platz
	mteil("W4Turm")
	mteil("W4Oben", Vector3(0, OBEN, 0))
	rohr(2.25, OBEN - 0.2, Vector3.ZERO)
	rohr(3.3, 0.9, Vector3(0, OBEN - 0.9, 0))
	adern = []
	flammen = []
	for i in 3:
		adern.append(mteil("W4Adern%d" % i))
		mteil("W4Schale", schale(i))
		flammen.append(mteil("W2Glut", schale(i) + Vector3(0, 1.1, 0)))
		licht(schale(i) + Vector3(0, 1.8, 0), Color(1, 0.72, 0.3), 9.0, 2.0)
	for i in STUFEN:
		var p := stufe(i)
		var s := mteil("W4Stufe", p, -deg_to_rad(i * WS))
		s.scale.z = 1.0
		rohr(1.05, 0.3, p - Vector3(0, 0.3, 0))
	mteil("W4Brunnen", BRUNNEN)
	rohr(0.95, 0.6, BRUNNEN)
	kammer(Vector3(0, OBEN, 1.2), 0.0)


func zeigen() -> void:
	super()
	for i in 3:
		var an_ := teil_ist(i) >= 1.0
		adern[i].visible = an_
		flammen[i].visible = an_
		if i < lichter.size():
			lichter[i].light_energy = 2.0 if an_ else 0.0


func nah(delta: float) -> void:
	super(delta)
	for p in glut_n.keys():
		if not traegt.has(p) or main._player(p) == null:
			glut_n[p].queue_free()
			glut_n.erase(p)
	for p in traegt:
		traegt[p] = float(traegt[p]) - delta
		var pl: Node3D = main._player(p)
		if pl == null:
			continue
		if not glut_n.has(p):
			glut_n[p] = mteil("W2Glut")
		var b := Basis(Vector3.UP, pl.yaw)
		glut_n[p].global_position = pl.global_position + b * Vector3(0.5, 1.45 + 0.05 * sin(uhr * 4.0), -0.9)
		glut_n[p].scale = Vector3.ONE * lerpf(0.12, 0.6, clampf(float(traegt[p]) / DAUER, 0.0, 1.0)) * (1.0 + 0.06 * sin(uhr * 13.0))
	for i in 3:
		if flammen[i].visible:
			flammen[i].scale = Vector3.ONE * (0.75 + 0.06 * sin(uhr * 5.0 + i))


func lauf(delta: float) -> void:
	if licht_rest.is_empty() or not multiplayer.is_server():
		return
	for p in licht_rest.keys():
		licht_rest[p] = float(licht_rest[p]) - delta
		if float(licht_rest[p]) > 0.0 and main._player(p) != null and bei(p, mitte(), 40.0) and not offen():
			continue
		licht_rest.erase(p)
		if not offen():
			main._tell(p, "Dein Licht ist ausgegangen. Hol dir unten am Brunnen ein neues.")
		_melden()


func _melden() -> void:
	sp.fx.rpc(z, "licht", [licht_rest])


func bitte(p: int, was: String, i: int) -> void:
	super(p, was, i)
	if offen():
		return
	if was == "schoepf" and bei(p, welt(BRUNNEN), 6.0):
		licht_rest[p] = DAUER
		_melden()
	elif was == "schale" and licht_rest.has(p) and i >= 0 and i < 3 and teil_ist(i) < 1.0 and bei(p, welt(schale(i)), 5.0):
		licht_rest.erase(p)
		_melden()
		weiter(i, 1.0, 1.0 / arbeit())


func stand() -> Array:
	return [] if offen() else [licht_rest]


func setze(d: Array) -> void:
	traegt = {}
	for p in d[0]:
		traegt[int(p)] = float(d[0][p])


func fx(was: String, d: Array) -> void:
	super(was, d)
	if was == "licht":
		setze(d)
		if node:
			ton("funkeln", welt(BRUNNEN), -4.0)


func teil_fx(i: int, _x: float) -> void:
	zeigen()
	ton("sz_stern", welt(schale(i)), 0.0, 0.8 + 0.15 * i)
	main.chips(welt(schale(i) + Vector3(0, 1.2, 0)), Color(1, 0.78, 0.35), 26)


func target() -> Array:
	var t: Array = super()
	if not t.is_empty() or offen():
		return t
	if traegt.has(main._my_id()):
		for i in 3:
			if teil_ist(i) < 1.0 and schaut(welt(schale(i) + Vector3(0, 0.9, 0)), 3.6, 0.7):
				return ["schale", i]
	if schaut(welt(BRUNNEN + Vector3(0, 0.6, 0)), 3.8, 0.7):
		return ["schoepf"]
	return []


func prompt(t: Array) -> String:
	return "[E] Licht schöpfen" if t[0] == "schoepf" else ("[E] Licht in die Schale legen" if t[0] == "schale" else super(t))


func probe() -> Array:
	var f := []
	glut_n[77] = node
	sp.abreissen(z)
	sp.errichten(z)
	if not glut_n.is_empty():
		f.append("turm: Licht vom abgebauten Platz")
	for i in STUFEN:  # jede Stufe ist mit einem Sprung zu schaffen (Sprunghöhe 0.94 m), und oben stößt man sich nicht
		var a := stufe(i)
		var b := stufe(i + 1) if i < STUFEN - 1 else Vector3(a.x, OBEN, a.z).normalized() * 3.3 * Vector3(1, 0, 1) + Vector3(0, OBEN, 0)
		if i == STUFEN - 1:
			b = (a * Vector3(1, 0, 1)).normalized() * 3.3 + Vector3(0, OBEN, 0)
		if b.y - a.y > 0.9 or (a * Vector3(1, 0, 1)).distance_to(b * Vector3(1, 0, 1)) > 3.0:
			f.append("turm: Stufe %d zu weit" % i)
		if OBEN - 1.0 - a.y < 2.1 and (a * Vector3(1, 0, 1)).length() - 1.0 < 3.2:
			f.append("turm: Kopf stößt an bei Stufe %d" % i)
	for i in 3:
		main.local_player.global_position = welt(schale(i))
		bitte(1, "schale", i)
		if teil_ist(i) > 0.0:
			f.append("turm: Schale ohne Licht")
		main.local_player.global_position = welt(BRUNNEN)
		bitte(1, "schoepf", 0)
		if i == 0:
			lauf(DAUER + 1.0)
			if not licht_rest.is_empty():
				f.append("turm: Licht geht nicht aus")
			bitte(1, "schoepf", 0)
		main.local_player.global_position = welt(schale(i))
		bitte(1, "schale", i)
		if teil_ist(i) < 1.0:
			f.append("turm: Schale %d bleibt dunkel" % i)
	return f


func bilder() -> Array:
	return [["", 0.42, Vector3(-4.0, 0.2, -13.0), Vector3(0, 7.0, 0), 0.25], ["_oben", 0.9, Vector3(-1.4, OBEN + 0.1, -2.6), Vector3(0, OBEN + 1.4, 1.2), 0.0, func():
		sofort_fertig()
		zeigen()
		await get_tree().create_timer(2.5).timeout]]
