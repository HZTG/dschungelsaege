extends "res://mitfahrt.gd"
## vv-mitte, ab Zone 9: Klausi, der kleine Neffe von Klapper-Klaus (Zone 3), zieht neben die Band am Lagerfeuer.
## Spielt die Band, tanzt er im Takt und klappert leise mit. Auf seine Rippen kann jeder klopfen, auch viele zugleich.
## Kommen in kurzer Zeit genug Töne zusammen, freut er sich so sehr, dass sein Kopf eine Runde durch die Luft hüpft. Sitzplätze gibt es keine.

const KGLB := "res://models/klapperklaus.glb"
const KLAUS := preload("res://spaet_klaus.gd")
const GR := 0.3
const HUEFTE := 3.3
const FREUT := 14                     # so viele Töne in FENSTER Sekunden
const FENSTER := 9.0
const HUEPF := 2.6

var leib: Node3D
var kopf_n: Node3D
var kiefer: Node3D
var rippen: Array = []
var beine: Array = []
var arme: Array = []
var schwanz: Array = []
var schlag := PackedFloat32Array([9, 9, 9, 9, 9, 9, 9, 9])
var toene: Array = []                 # Host: wann die letzten Töne kamen
var letzter := {}
var huepf := 9.0
var takt_alt := -1
var tanz := 0.0


func _init() -> void:
	z = -13
	ab = 9
	plaetze = 0
	titel = "Klausi"
	neu_text = "Der kleine Knochen-Neffe klappert jetzt mit der Band."
	icon = "sz_3"
	PLATZ = AABB(Vector3(-2.2, 0.1, -1.0), Vector3(4.4, 2.6, 2.0))


func _ort() -> void:
	var w := Node3D.new()
	w.scale = Vector3.ONE * GR
	node.add_child(w)
	leib = Node3D.new()
	leib.position = Vector3(0.8, HUEFTE, 0)
	w.add_child(leib)
	_k("Rueckgrat", Vector3.ZERO, leib)
	rippen = []
	for i in 8:
		rippen.append(_k("Rippe%d" % i, Vector3((3.5 - i) * KLAUS.ABST, 0.2, 0), leib))
	kopf_n = Node3D.new()
	kopf_n.position = Vector3(4.75, 1.75, 0)
	leib.add_child(kopf_n)
	_k("Schaedel", Vector3.ZERO, kopf_n).scale = Vector3.ONE * 1.35  # junge Saurier haben große Köpfe
	kiefer = _k("Kiefer", Vector3(0.24, -0.08, 0), kopf_n)
	kiefer.scale = Vector3.ONE * 1.35
	schwanz = []
	var m: Node3D = leib
	for i in 3:
		var s := Node3D.new()
		s.position = Vector3(-4.0 if i == 0 else -1.72, 0, 0)
		s.scale = Vector3.ONE * (0.9 if i == 0 else 0.8)
		m.add_child(s)
		_k("Schwanz", Vector3.ZERO, s)
		schwanz.append(s)
		m = s
	beine = []
	arme = []
	for q in [-1.0, 1.0]:
		beine.append(_k("Bein", Vector3(-3.1, -0.15, q * 0.85), leib))
		arme.append(_k("Arm", Vector3(3.4, -0.8, q * 0.85), leib))
	kiste(Vector3(3.0, 1.9, 0.6), Vector3(0.24, 0.95, 0))


func _k(mesh: String, pos: Vector3, eltern: Node3D) -> MeshInstance3D:
	var mi := teil(mesh, pos, 0.0, eltern, KGLB)
	mi.material_override = main.zonen.blick_stoff
	return mi


func rippe(i: int) -> Vector3:
	return Vector3(0.8 + (3.5 - i) * KLAUS.ABST, HUEFTE - 0.9, -1.2) * GR


func lauf(delta: float) -> void:
	huepf += delta


func _nah(delta: float) -> void:
	var spielt: bool = main.juke.playing
	tanz = move_toward(tanz, 1.0 if spielt or huepf < HUEPF else 0.0, delta * 1.5)
	var puls: float = main.juke.puls()
	var w := puls * PI
	if spielt and int(puls) != takt_alt:
		takt_alt = int(puls)
		ton("holzblock" if takt_alt % 2 == 0 else "rassel", Vector3(0, 1, 0), -17.0, 1.3, true)
	leib.position.y = HUEFTE + tanz * 0.4 * absf(sin(w))
	leib.rotation = Vector3(tanz * 0.12 * sin(w), 0, tanz * 0.09 * sin(w * 0.5))
	for q in 2:
		beine[q].rotation.z = tanz * 0.5 * maxf(0.0, sin(w + PI * q))
		arme[q].rotation.z = tanz * (1.1 + 0.7 * sin(w * 2.0 + q))
	for i in schwanz.size():
		schwanz[i].rotation = Vector3(0, 0.06 * sin(uhr * 0.9 - i) * (1.0 - tanz) + tanz * 0.4 * sin(w - i * 0.8), -0.1)
	for i in 8:
		schlag[i] += delta
		rippen[i].rotation.z = exp(-schlag[i] * 5.0) * sin(schlag[i] * 38.0) * 0.2 if schlag[i] < 1.2 else 0.0
	var u := clampf(huepf / HUEPF, 0.0, 1.0)  # der Kopf hüpft hoch, dreht sich und landet wieder auf dem Hals
	kopf_n.position = Vector3(4.75, 1.75 + 13.0 * 4.0 * u * (1.0 - u) * 0.5, 0)
	kopf_n.rotation = Vector3(0, u * TAU * 3.0 + 0.5 * sin(w * 0.5) * tanz + 0.5, tanz * 0.25 * sin(w) - 0.12)
	kiefer.rotation.z = -0.08 - tanz * 0.4 * absf(sin(w)) - (0.5 if u < 1.0 else 0.0)


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, i: int) -> void:
	var ms := Time.get_ticks_msec()
	if was != "ton" or i < 0 or i > 7 or ms - int(letzter.get(s, -9999)) < 90:
		return
	letzter[s] = ms
	fx.rpc("ton", [i])
	toene = toene.filter(func(x): return ms - x < FENSTER * 1000.0) + [ms]
	if toene.size() >= FREUT and huepf > HUEPF + 3.0:
		toene = []
		fx.rpc("huepf", [])


func passiert(was: String, d: Array) -> void:
	if was == "ton":
		var i := int(d[0])
		schlag[i] = 0.0
		ton("marimba", rippe(i), -1.0, 2.0 * pow(2.0, KLAUS.HALB[i] / 12.0), true)
		if node and not headless:
			main.chips(welt(rippe(i)), KLAUS.FARBEN[i], 3)
	elif was == "huepf":
		huepf = 0.0
		ton("boing", Vector3(1.6, 1.5, 0), 0.0, 1.2)
		ton("rassel", Vector3(0, 1, 0), 0.0)
		ton("kicher", Vector3(0, 1, 0), -4.0, 1.4)


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if not steht():
		return []
	var i: int = main.interact.bester(range(8).map(func(k): return [welt(rippe(k)), 3.2, 0.6]), self)
	return [] if i < 0 else ["ton", i]


func prompt(_t: Array) -> String:
	return "[E] Auf Klausis Rippe klopfen"


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(Vector3(0, 0, 40))
	req("ton", 1)
	if not toene.is_empty():
		f.append("klausi klingt von weitem")
	lp.global_position = welt(Vector3(0, 0.2, -2))
	for i in FREUT:
		letzter.clear()
		req("ton", i % 8)
	if huepf > 0.1:
		f.append("klausi freut sich nicht")
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("klausi", Vector3(-0.6, 0.4, -4.0), Vector3(0.2, 1.1, 0), 0.05)
	pose("klausi_feuer", Vector3(0.0, 0.4, -9.0), Vector3(0.2, 1.1, 0), 0.05)
	pose("klausi_kopf", Vector3(1.6, 0.4, -5.2), Vector3(0.6, 1.6, 0), 0.12, func(): huepf = 0.7)
