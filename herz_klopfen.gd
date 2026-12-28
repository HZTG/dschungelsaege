extends "res://herz.gd"
## Zone 12, Kapitel 3: im Knoten klopft ein Herz und springt von Astloch zu Astloch. Wo es leuchtet, haut man drauf, bevor es weiter hüpft.

const LOECHER := 8
const R := 3.25
const HOCH := 1.5
const NOETIG := 14
const NACH_MS := 500        # so lange zählt ein zweiter Mitspieler noch auf dem alten Loch
const JE := 4               # so viele Treffer mehr je weiterem Mitspieler

var loch := 0
var rest := 4.0              # Host: so lange bleibt es noch
var glut_n: MeshInstance3D
var koerper: Array = []
var klopf := 0.0
var spring := 1.0
var von := 0
var weg_ms := -9999          # da ist es weggehüpft
var schlag_ort := -1         # Funken am alten Loch
var zuletzt := 0             # Host: wer es zuletzt getroffen hat


func aufgabe() -> String:
	return "In einem Wurzelknoten klopft ein Herz. Hau auf das Astloch, das gerade leuchtet, bevor es weiter hüpft."


func loch_ort(i: int) -> Vector3:
	return P(22.5 + 45.0 * i, R, HOCH)


func bauen() -> void:
	mteil("W2Knoten")
	koerper = []
	for i in LOECHER:
		mteil("W2Loch", loch_ort(i), -deg_to_rad(22.5 + 45.0 * i))
		koerper.append(axt_ziel(i, 0.75, 2.6, P(22.5 + 45.0 * i, R - 0.35)))
	rohr(2.9, 4.6, Vector3.ZERO)
	for w in [60.0, 118.0, 240.0, 300.0]:
		rohr(0.85, 4.0, P(w, 8.2))
	glut_n = mteil("W2Glut", loch_ort(loch))
	licht(P(22.5, R + 1.4, HOCH), Color(1, 0.72, 0.3), 6.0, 2.0)
	kammer(P(0, 3.4), 0.0)


func zeigen() -> void:
	super()
	glut_n.visible = not offen()


func nah(delta: float) -> void:
	super(delta)
	if offen():
		return
	spring = minf(1.0, spring + delta * 3.5)
	var a := loch_ort(von)
	var b := loch_ort(loch)
	var w := lerp_angle(deg_to_rad(22.5 + 45.0 * von), deg_to_rad(22.5 + 45.0 * loch), spring)
	glut_n.position = P(rad_to_deg(w), R + 0.15 + 0.7 * sin(PI * spring), lerpf(a.y, b.y, spring) + 0.9 * sin(PI * spring))
	var schlag := pow(maxf(0.0, sin(uhr * (4.0 + 0.25 * summe() * NOETIG))), 6.0)
	glut_n.scale = Vector3.ONE * (0.85 + 0.35 * schlag)
	if not lichter.is_empty():
		lichter[0].position = P(rad_to_deg(w), R + 1.4, HOCH)
	klopf -= delta
	if klopf <= 0.0:
		klopf = 0.8
		ton("herz", glut_n.global_position, 0.0, 0.6)


func _naechstes() -> void:
	var neu := posmod(loch + ([-3, -2, -1, 1, 2, 3] as Array).pick_random(), LOECHER)
	rest = lerpf(4.4, 3.0, teil_ist(0))
	sp.fx.rpc(z, "loch", [neu])


func lauf(delta: float) -> void:
	if not multiplayer.is_server() or offen():
		return
	rest -= delta
	if rest <= 0.0:
		if leute_nah():
			_naechstes()
		else:
			rest = 1.0


func leute_nah() -> bool:
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < NAH:
			return true
	return false


func ziel_axt(i: int) -> Dictionary:
	if i < 0 or i >= LOECHER or offen():
		return {}
	return {"name": "Klopfendes Herz", "pos": welt(P(22.5 + 45.0 * i, R - 0.35)), "r": 0.75, "teil": teil_ist(0), "sperre": "" if i == loch or _eben(i) else "Hier klopft es gerade nicht. Such das leuchtende Astloch!"}


## Zwei Mitspieler hauen fast zugleich auf dasselbe Loch: der zweite Schlag zählt auch noch
func _eben(i: int) -> bool:
	return i == von and i != loch and Time.get_ticks_msec() - weg_ms < NACH_MS


func hieb(p: int, i: int, _sek: float) -> void:
	if i != loch:
		if _eben(i) and p != zuletzt:
			zuletzt = p
			sp.fx.rpc(z, "nach", [i])
			weiter(0, 1.0 / (NOETIG + JE * (leute() - 1)) * arbeit(), 1.0)
		return
	zuletzt = p
	weiter(0, 1.0 / (NOETIG + JE * (leute() - 1)) * arbeit(), 1.0)
	if not offen():
		_naechstes()


func stand() -> Array:
	return [] if offen() else [loch]


func setze(d: Array) -> void:
	if int(d[0]) != loch and not multiplayer.is_server():
		fx("loch", d)


func fx(was: String, d: Array) -> void:
	super(was, d)
	if was == "nach":
		schlag_ort = clampi(int(d[0]), 0, LOECHER - 1)
	if was == "loch":
		weg_ms = Time.get_ticks_msec()
		von = loch
		loch = int(d[0])
		spring = 0.0
		if node:
			ton("boing" if main.sfx.has("huepf") else "pop", welt(loch_ort(loch)), -4.0, 0.8)


func teil_fx(_i: int, x: float) -> void:
	var o := welt(loch_ort(loch if schlag_ort < 0 else schlag_ort))
	schlag_ort = -1
	main.chips(o, Color(1.0, 0.75, 0.3), 14)
	ton("herz", o, 4.0, 0.9 + 0.5 * x)
	if glut_n:
		main.float_text(o + Vector3(0, 1.4, 0), "%d von %d" % [roundi(x * (NOETIG + JE * (leute() - 1))), NOETIG + JE * (leute() - 1)], Color(1, 0.8, 0.4), 60)


func probe() -> Array:
	var f := []
	var falsch := posmod(loch + 1, LOECHER)
	hieb(1, falsch, 1.0)
	if teil_ist(0) > 0.0 or ziel_axt(falsch).sperre == "":
		f.append("klopfen: falsches Loch zählt")
	var erst := loch
	hieb(1, erst, 1.0)
	var ein: float = teil_ist(0)
	hieb(1, erst, 1.0)
	if teil_ist(0) != ein:
		f.append("klopfen: derselbe zählt doppelt")
	hieb(2, erst, 1.0)
	if teil_ist(0) <= ein:
		f.append("klopfen: der Zweite zählt nicht")
	weg_ms = -9999
	if ziel_axt(erst).sperre == "":
		f.append("klopfen: altes Loch bleibt offen")
	var n := 0
	while not offen() and n < 60:
		var alt := loch
		hieb(1, loch, 1.0)
		if loch == alt and not offen():
			f.append("klopfen: Herz bleibt sitzen")
		n += 1
	if n < NOETIG - 2:
		f.append("klopfen: nur %d Treffer" % n)
	return f


func bilder() -> Array:
	return [["", 0.9, Vector3(3.0, 0.2, -14.0), Vector3(0, 3.0, 0), 0.05], ["_loch", 0.45, Vector3(4.2, 0.2, -7.0), Vector3(0.6, 1.8, -2.0), 0.0]]
