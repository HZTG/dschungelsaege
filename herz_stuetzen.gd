extends "res://herz.gd"
## Zone 17, Kapitel 4: die müde Wurzel liegt auf ihrer Herzkammer. Vier Stämme holen, auf die leuchtenden Plätze stellen und
## einschlagen: jeder drückt sie ein Stück höher. Stand je Platz: 0 leer, ab 0.02 steht ein Stamm, 1 = eingeschlagen.

const PLAETZE := [-4.0, -0.8, 2.4, 5.6]
const VORN := -1.45
const DREH := Vector3(-8.0, 0, 0)
const TIEF := 7.0            # Grad am Anfang
const JE := 4.4              # Grad je Stamm
const SEK := 12.0
const BOCK := Vector3(-6.1, 0, -5.4)

var wurzel: Node3D
var stuetzen: Array = []
var platz_n: Array = []
var koerper: Array = []
var vorrat: Array = []
var traegt := {}             # alle: Spieler -> true
var schulter := {}
var winkel := TIEF


func teile_zahl() -> int:
	return 4


func aufgabe() -> String:
	return "Eine müde Riesenwurzel liegt auf dem Boden. Trag Stämme zu den leuchtenden Plätzen und schlag sie mit der Axt fest."


func _soll() -> float:
	return TIEF + JE * summe()


## Unterseite der Wurzel über dem Platz
func hoehe(x: float, grad: float) -> float:
	return maxf(0.35, (x - DREH.x) * tan(deg_to_rad(grad)) + 0.55)


func bauen() -> void:
	schulter = {}  # die alten hingen am abgebauten Platz
	mteil("W3Boden")
	wurzel = Node3D.new()
	wurzel.position = DREH
	node.add_child(wurzel)
	mteil("W3Wurzel", Vector3.ZERO, 0.0, wurzel)
	kiste(Vector3(12.5, 1.6, 1.7), Vector3(9.3, 1.7, 0), wurzel)
	rohr(1.8, 3.2, DREH)
	mteil("W3Bock", BOCK, 0.5)
	kiste(Vector3(2.4, 1.0, 1.8), BOCK + Vector3(0, 0.5, 0), null, Vector3(0, 0.5, 0))
	vorrat = []
	for i in 4:
		var s := mteil("W3Stamm", BOCK + Basis(Vector3.UP, 0.5) * Vector3([-0.55, 0.0, 0.55, 0.0][i], [0.46, 0.46, 0.46, 0.88][i], 0), 0.5)
		vorrat.append(s)
	stuetzen = []
	platz_n = []
	koerper = []
	for i in 4:
		platz_n.append(mteil("W3Platz", Vector3(PLAETZE[i], 0, VORN)))
		var s := mteil("W3Stuetze", Vector3(PLAETZE[i], 0, VORN))
		s.scale.y = hoehe(PLAETZE[i], TIEF + 4.0 * JE) + 0.4
		stuetzen.append(s)
		koerper.append(axt_ziel(i, 0.42, 2.4, Vector3(PLAETZE[i], 0, VORN)))
	kammer(Vector3(3.6, 0, 3.6), 0.0)
	winkel = _soll()
	_lage()


func _lage() -> void:
	wurzel.rotation.z = deg_to_rad(winkel)
	for i in 4:
		stuetzen[i].position.y = hoehe(PLAETZE[i], winkel) - float(stuetzen[i].scale.y)


func zeigen() -> void:
	super()
	var frei := 4
	for i in 4:
		var x := teil_ist(i)
		stuetzen[i].visible = x > 0.0
		koerper[i].disabled = x <= 0.0
		platz_n[i].visible = x <= 0.0
		if x > 0.0:
			frei -= 1
	for i in 4:
		vorrat[i].visible = i < frei - traegt.size()


func nah(delta: float) -> void:
	super(delta)
	var s := _soll()
	if absf(winkel - s) > 0.003:
		winkel = lerpf(winkel, s, minf(1.0, delta * 3.0))
		_lage()
	_schulter()


func _schulter() -> void:
	for p in schulter.keys():
		if not traegt.has(p) or main._player(p) == null:
			schulter[p].queue_free()
			schulter.erase(p)
	for p in traegt:
		var pl: Node3D = main._player(p)
		if pl == null:
			continue
		if not schulter.has(p):
			schulter[p] = mteil("W3Stamm")
		var b := Basis(Vector3.UP, pl.yaw)
		schulter[p].global_transform = Transform3D(b, pl.global_position + b * Vector3(0.45, 1.75, 0.0))


func lauf(_delta: float) -> void:
	if traegt.is_empty() or not multiplayer.is_server():
		return
	for p in traegt.keys():  # weg vom Platz oder nicht mehr da: der Stamm liegt wieder auf dem Bock
		var pl: Node3D = main._player(p)
		if pl == null or main._flat(pl.global_position).distance_to(mitte()) > 30.0:
			traegt.erase(p)
			sp.fx.rpc(z, "traegt", [traegt.keys()])
			return


func bitte(p: int, was: String, i: int) -> void:
	super(p, was, i)
	if offen():
		return
	if was == "nimm" and not traegt.has(p) and bei(p, welt(BOCK), 6.0):
		var leer := range(4).filter(func(k): return teil_ist(k) <= 0.0).size()
		if traegt.size() < leer:
			traegt[p] = true
			sp.fx.rpc(z, "traegt", [traegt.keys()])
	elif was == "stell" and traegt.has(p) and i >= 0 and i < 4 and teil_ist(i) <= 0.0 and bei(p, welt(Vector3(PLAETZE[i], 0, VORN)), 5.5):
		traegt.erase(p)
		meins().d[i] = 0.02
		main.sync_prog.rpc(main.prog)
		sp.fx.rpc(z, "traegt", [traegt.keys()])
		sp.fx.rpc(z, "teil", [i, 0.02])


func stand() -> Array:
	return [] if offen() else [traegt.keys()]


func setze(d: Array) -> void:
	if not multiplayer.is_server():
		traegt = {}
		for p in d[0]:
			traegt[int(p)] = true


func fx(was: String, d: Array) -> void:
	super(was, d)
	if was == "traegt":
		setze(d)
		if node:
			ton("holzblock", welt(BOCK), -2.0, 1.1)
			zeigen()


func ziel_axt(i: int) -> Dictionary:
	if i < 0 or i > 3 or teil_ist(i) <= 0.0 or teil_ist(i) >= 1.0:
		return {}
	return {"name": "Stamm festschlagen", "pos": welt(Vector3(PLAETZE[i], 0, VORN)), "r": 0.42, "teil": teil_ist(i)}


func hieb(_p: int, i: int, sek: float) -> void:
	if i >= 0 and i < 4 and teil_ist(i) > 0.0:
		weiter(i, sek, SEK)


func teil_fx(i: int, x: float) -> void:
	var o := welt(Vector3(PLAETZE[i], 1.0, VORN))
	zeigen()
	main.chips(o, Color(0.8, 0.6, 0.35), 6)
	ton("holzblock", o, 0.0, 0.8 + 0.4 * x)
	if x >= 1.0:
		ton("creak", welt(Vector3(3, 3, 0)), 5.0, 0.5)
		main._shake_near(o, 0.5, 30.0)
		main.chips(welt(Vector3(PLAETZE[i], hoehe(PLAETZE[i], winkel), 0)), Color(0.5, 0.7, 0.3), 24)


func target() -> Array:
	var t: Array = super()
	if not t.is_empty() or offen():
		return t
	if traegt.has(main._my_id()):
		for i in 4:
			if teil_ist(i) <= 0.0 and schaut(welt(Vector3(PLAETZE[i], 0.4, VORN)), 3.8, 0.7):
				return ["stell", i]
	elif vorrat.size() == 4 and vorrat[0].visible and schaut(welt(BOCK + Vector3(0, 0.8, 0)), 4.0, 0.7):
		return ["nimm"]
	return []


func prompt(t: Array) -> String:
	return "[E] Stamm auf die Schulter nehmen" if t[0] == "nimm" else ("[E] Stamm hier hinstellen" if t[0] == "stell" else super(t))


func probe() -> Array:
	var f := []
	schulter[77] = node
	sp.abreissen(z)
	sp.errichten(z)
	if not schulter.is_empty():  # ein freigegebener Stamm hier heißt: das Spiel stürzt beim Wiederkommen ab
		f.append("stützen: Stamm vom abgebauten Platz")
	for i in 4:
		hieb(1, i, 99.0)
		if teil_ist(i) > 0.0:
			f.append("stützen: ohne Stamm")
		main.local_player.global_position = welt(BOCK)
		bitte(1, "nimm", 0)
		bitte(1, "nimm", 0)
		if traegt.size() != 1:
			f.append("stützen: trägt %s" % [traegt])
		main.local_player.global_position = welt(Vector3(PLAETZE[i], 0, VORN - 1.0))
		bitte(1, "stell", i)
		if not traegt.is_empty() or teil_ist(i) <= 0.0:
			f.append("stützen: Stamm %d steht nicht" % i)
		var n := 0
		while teil_ist(i) < 1.0 and n < 200:
			hieb(1, i, main.tool_cd())
			n += 1
	return f


func bilder() -> Array:
	return [["", 0.45, Vector3(-1.0, 0.2, -13.0), Vector3(-1.0, 2.4, 0), 0.05], ["_halb", 0.36, Vector3(6.5, 0.2, -9.5), Vector3(0.5, 2.6, 0), 0.05, func():
		meins()["d"] = [1.0, 1.0, 0.4, 0.0]
		zeigen()
		await get_tree().create_timer(2.5).timeout]]
