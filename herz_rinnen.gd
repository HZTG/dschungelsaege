extends "res://herz.gd"
## Zone 7, Kapitel 2: die durstige Wurzel. Fünf Rinnen drehen sich auf Zapfen, ein Seil dreht immer die nächste mit.
## Wer von der Quelle her anfängt, bringt das Wasser Stück für Stück bis zum Maul. Sie trinkt zweimal.

const W := [105.0, 131.0, 157.0, 183.0, 209.0, 235.0]
const R := 7.0
const HOEHE := [1.72, 1.6, 1.48, 1.36, 1.24]
const WIRR := [[1, 3, 2, 1, 2], [2, 1, 1, 3, 1]]   # Achtel-Drehungen am Anfang, je Durst
const TAKT := 220

var rinnen: Array = []
var wasser: Array = []
var stellung: Array = [1, 3, 2, 1, 2]
var ist: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var platsch: CPUParticles3D
var maul: Node3D
var bogen: MeshInstance3D
var srv := {}
var pause := 0.0             # Host: sie schluckt gerade
var schluck := -1.0


func teile_zahl() -> int:
	return 2


func aufgabe() -> String:
	return "Eine Riesenwurzel hat Durst. Dreh die Rinnen, bis das Wasser in ihr Maul läuft. Fang an der Quelle an."


func knoten(i: int) -> Vector3:
	return P(W[i], R)


func mitte_(i: int) -> Vector3:
	return (knoten(i) + knoten(i + 1)) * 0.5 + Vector3(0, HOEHE[i], 0)


func richtung(i: int) -> Vector3:
	return (knoten(i + 1) - knoten(i)).normalized()


func bauen() -> void:
	mteil("W1Boden")
	bogen = mteil("W1Bogen")
	rohr(1.5, 3.0, Vector3(-9.5, 0, -0.4))
	rohr(1.1, 3.0, Vector3(9.4, 0, 2.0))
	var q := knoten(0) - richtung(0) * 1.2
	mteil("W1Quelle", q)
	rohr(1.25, 2.1, q)
	rinnen = []
	wasser = []
	for i in 5:
		var m := mitte_(i)
		var pf := mteil("W1Pfosten", m * Vector3(1, 0, 1))
		pf.scale.y = m.y - 0.3
		rohr(0.25, m.y - 0.1, m * Vector3(1, 0, 1))
		var g := Node3D.new()
		g.position = m
		node.add_child(g)
		mteil("W1Rinne", Vector3.ZERO, 0.0, g)
		wasser.append(mteil("W1Wasser", Vector3.ZERO, 0.0, g))
		rinnen.append(g)
		ist[i] = float(stellung[i])
	maul = Node3D.new()
	var d := richtung(4)
	maul.position = knoten(5) + d * 0.5
	maul.rotation.y = atan2(d.z, -d.x)
	node.add_child(maul)
	mteil("W1Maul", Vector3.ZERO, 0.0, maul)
	rohr(0.8, 1.9, maul.position + d * 0.5)
	platsch = staub(Vector3.ZERO, Color(0.6, 0.88, 1.0), 14, 0.6, Vector3(0, 1.6, 0), 0.12, 0.08, 7.0)
	kammer(Vector3(0, 0, 1.0), 0.0)
	_stellen()


## So weit läuft das Wasser: Nummer der ersten schiefen Rinne, 5 = bis ins Maul
func weit() -> int:
	for i in 5:
		if int(stellung[i]) != 0:
			return i
	return 5


func _stellen() -> void:
	if node == null:
		return
	var w := 5 if offen() else weit()
	for i in 5:
		wasser[i].visible = i < w
	var k := mini(w, 4)
	platsch.position = knoten(k) + Vector3(0, float(HOEHE[k]) + 0.1, 0) if w < 5 else maul.position + Vector3(0, 1.2, 0)


func zeigen() -> void:
	super()
	_stellen()


func nah(delta: float) -> void:
	super(delta)
	for i in 5:
		var soll := 0.0 if offen() else float(stellung[i])
		ist[i] = lerpf(ist[i], ist[i] + wrapf(soll - float(ist[i]), -2.0, 2.0), minf(1.0, delta * 9.0))
		var d := richtung(i)
		rinnen[i].rotation.y = atan2(-d.z, d.x) + float(ist[i]) * PI / 4.0
	if schluck >= 0.0:  # drei dicke Schlucke wandern die Wurzel hoch
		schluck += delta
		var s := maxf(0.0, sin(schluck * 5.0)) * (1.0 - schluck / 3.8)
		maul.scale = Vector3(1.0 + 0.16 * s, 1.0 + 0.1 * s, 1.0 + 0.16 * s)
		bogen.scale = Vector3.ONE * (1.0 + 0.018 * s)
		if schluck > 3.8:
			schluck = -1.0
	else:
		maul.rotation.z = sin(uhr * 1.7) * 0.04 if not offen() else 0.0


func lauf(delta: float) -> void:
	if not multiplayer.is_server() or pause <= 0.0:
		return
	pause -= delta
	if pause <= 0.0:
		_runde()


## Host: getrunken. Beim ersten Mal hat sie danach noch Durst
func _runde() -> void:
	var d: Array = meins().d
	var i := 0 if float(d[0]) < 1.0 else 1
	stellung = WIRR[1].duplicate()
	d[i] = 1.0
	sp.fx.rpc(z, "teil", [i, 1.0])
	sp.fx.rpc(z, "steht", [stellung])
	if i == 1:
		geschafft()
	else:
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "Glucks! Die Wurzel hat noch Durst. Einmal noch!")


func bitte(p: int, was: String, i: int) -> void:
	super(p, was, i)
	if was != "dreh" or offen() or pause > 0.0 or i < 0 or i > 4 or not bei(p, welt(mitte_(i)), 6.0):
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(srv.get(p, -9999)) < TAKT:
		return
	srv[p] = jetzt
	for k in [i, i + 1]:
		if k < 5:
			stellung[k] = (int(stellung[k]) + 1) % 4
	sp.fx.rpc(z, "steht", [stellung])
	if weit() == 5:
		pause = 3.6
		sp.fx.rpc(z, "trinkt", [])


func stand() -> Array:
	return [] if offen() else [stellung]


func setze(d: Array) -> void:
	if not multiplayer.is_server() and d[0] != stellung:
		stellung = d[0]
		_stellen()


func fx(was: String, d: Array) -> void:
	super(was, d)
	if was == "steht":
		stellung = (d[0] as Array).duplicate()
		if node:
			ton("creak", mitte() + Vector3(0, 1.5, 0), -2.0, 1.5)
			_stellen()
	elif was == "trinkt" and node:
		schluck = 0.0
		ton("spritz", maul.global_position, 2.0, 0.7)
		main.chips(maul.global_position + Vector3(0, 1.4, 0), Color(0.5, 0.85, 1.0), 30)


func teil_fx(i: int, _x: float) -> void:
	ton("z_grollen", maul.global_position, -2.0, 1.8 + 0.3 * i)


func target() -> Array:
	var t: Array = super()
	if not t.is_empty() or offen():
		return t
	for i in 5:
		if schaut(welt(mitte_(i)), 3.4, 0.82):
			return ["dreh", i]
	return []


func prompt(t: Array) -> String:
	return "[E] Rinne drehen" if t[0] == "dreh" else super(t)


func probe() -> Array:
	var f := []
	stellung = WIRR[0].duplicate()
	for runde in 2:
		if weit() == 5:
			f.append("rinnen %d schon gelöst" % runde)
		for i in 5:
			main.local_player.global_position = welt(mitte_(i))
			var n := 0
			while int(stellung[i]) != 0 and n < 5:
				srv.clear()
				bitte(1, "dreh", i)
				n += 1
		if weit() != 5 or pause <= 0.0:
			f.append("rinnen %d: %s" % [runde, stellung])
		bitte(1, "dreh", 0)
		lauf(10.0)
	stellung = WIRR[0].duplicate()
	return f


func bilder() -> Array:
	return [["", 0.42, Vector3(4.0, 0.2, -11.5), Vector3(-1.0, 2.8, 4.0), 0.05], ["_fast", 0.42, Vector3(-1.5, 0.4, -1.0), Vector3(-1.0, 1.2, 7.0), -0.05, func():
		stellung = [0, 0, 0, 1, 2]
		_stellen()
		await get_tree().create_timer(1.5).timeout]]
