extends "res://fernort.gd"
## Runde 215, Zone 2: Kordula, eine riesige Schlange, die nur kuscheln will. Sie liegt aufgerollt im Nest. Wer sie fragt, wird mit allen, die daneben stehen,
## ganz sanft eingewickelt. Zurück geht es im Rückwärtsgang, und der piept. Jeden Camp-Tag mit Kuscheln strickt sie einen Ring weiter an ihrem Schal.
## Der ganze Weg ist eine feste Linie, die Schlange rutscht nur darauf vor und zurück: so sehen alle dasselbe. Stand: prog.fern.schlange {k: Ringe, d: Tag}

const PLATZ := AABB(Vector3(-5.6, 0, -5.4), Vector3(11.2, 3.2, 11.4))
const NEST := Vector3(0, 0, 2.6)
const GLIEDER := 35
const ABST := 0.55
const FEIN := 0.25
const DICK := 0.54
const RAUS := 3.2             # Sekunden bis eingewickelt, je Strecke
const HALTEN := 5.5
const ZURUECK := 6.0
const RINGE := 12
const HALLO := ["Sssss... Ssschön, dass du da bisst! Magssst du kussscheln?", "Ich beissse nicht. Ich habe nur einen Zahn, und der isst zum Pfeifen.", "Alle rennen immer weg. Dabei habe ich extra gebadet!", "Zwanzig Meter Kussschel-Schlange. Du mussst nur Ja sssagen."]
const DRUECK := ["Hmmmmm! Ssso ein sssüßes Päckchen!", "Drücken! Aber nur ein bisssschen!", "Ihr sseid ssso schön warm!", "Jetzt habe ich dich zum Fressssen gern. Alssso, nur gern!"]
const PIEP := ["Piep! Piep! Lange Schlange fährt rückwärtsss!", "Vorsssicht, ich ssetze zurück!"]

var body: Array = []          # zwei MultiMesh: jedes zweite Glied hat Flecken
var kopf: Node3D
var zunge: Node3D
var lid: Node3D
var schal: Array = []
var schal_ende: Node3D
var linie := PackedVector3Array()
var ruhe_m := 0.0             # so weit ist der Kopf auf dem Weg, wenn sie im Nest liegt
var ende_m := 0.0
var start := -1.0             # uhr beim Losschlängeln, -1 = sie liegt im Nest
var mitte := Vector3(0, 0, -3)
var weite := 1.5
var dabei: Array = []
var teil_ := -1
var piep := 0.0
var gruss := false
var belegt := 0.0             # Host


func _init() -> void:
	glb = "res://models/tiere215.glb"
	_fern("schlange", 2, 6.2, "Kordula, die Kuschelschlange", "Lumi: Da vorne liegt etwas sehr Langes im Moos. Es schnurrt. Können Schlangen schnurren?")


func wartet() -> bool:
	return x("k") > 0 and x("k") < RINGE


func aufbau() -> void:
	fern("KoNest", NEST).scale = Vector3(1.0, 1.0, 1.0)
	body = []
	for v in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh(glb, "KoGlied%d" % v)
		mm.instance_count = (GLIEDER + 1 - v) / 2
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = main.zonen.blick_stoff
		mi.custom_aabb = AABB(Vector3(-7, -1, -8), Vector3(14, 6, 15))
		mi.visibility_range_end = SICHT
		drin.add_child(mi)
		body.append(mm)
	kopf = gelenk(Vector3.ZERO)
	kopf.scale = Vector3.ONE * 0.62
	fern("KoKopf", Vector3.ZERO, kopf)
	zunge = fern("KoZunge", Vector3(0, -0.05, -1.75), kopf)
	lid = fern("KoLid", Vector3.ZERO, kopf)
	schal = []
	for i in RINGE:
		schal.append(fern("KoSchal%d" % (i % 4), Vector3.ZERO, null, 0.57))
	schal_ende = fern("KoSchalEnde", Vector3.ZERO, null, 0.62)
	saeule(2.9, 0.55, NEST)
	start = -1.0
	_linie(mitte, weite)
	_schal()


func _schal() -> void:
	for i in schal.size():
		schal[i].visible = i < x("k")
	schal_ende.visible = x("k") > 0


## Aufgerollt im Nest, dann über den eigenen Rand nach vorn und in Schleifen um die Mitte m
func _linie(m: Vector3, r: float) -> void:
	var roh := PackedVector3Array()
	for i in 121:
		var t := i / 120.0
		var w := -t * TAU * 2.25 + 2.0
		roh.append(NEST + Vector3(cos(w), 0, sin(w)) * lerpf(2.45, 0.62, t) + Vector3(0, 0.62 + 0.75 * smoothstep(0.82, 1.0, t), 0))
	var nest_n := roh.size()
	for p in [Vector3(0, 1.75, 1.6), Vector3(0, 1.85, 0.4), Vector3(0.2, 1.3, -0.4)]:
		roh.append(NEST * Vector3(1, 0, 0) + p)
	for i in 91:
		var t := i / 90.0
		var w := PI * 0.5 - t * TAU * 2.05
		roh.append(m + Vector3(cos(w) * r, 0.5 + 1.25 * t, sin(w) * r))
	for mal in 3:
		for i in range(nest_n - 6, nest_n + 12):
			roh[i] = (roh[i - 1] + roh[i] * 2.0 + roh[i + 1]) / 4.0
	# gleichmäßig verteilen: dann ist ein Meter Weg immer gleich viele Punkte
	linie = PackedVector3Array([roh[0]])
	var rest := FEIN
	ruhe_m = 0.0
	for i in range(1, roh.size()):
		var a := roh[i - 1]
		var l := a.distance_to(roh[i])
		var s := 0.0
		while l - s >= rest:
			s += rest
			linie.append(a.lerp(roh[i], s / l))
			rest = FEIN
		rest -= l - s
		if i == nest_n - 1:
			ruhe_m = (linie.size() - 1) * FEIN
	ende_m = (linie.size() - 1) * FEIN


func _bei(m: float) -> Vector3:
	var f := clampf(m / FEIN, 0.0, linie.size() - 1.001)
	var i := int(f)
	return linie[i].lerp(linie[i + 1], f - i)


## Wo der Kopf gerade ist: [Meter, Abschnitt 0 hin, 1 drücken, 2 zurück]
func _kopf_m() -> Array:
	if start < 0.0:
		return [ruhe_m, -1]
	var t := uhr - start
	if t < RAUS:
		return [lerpf(ruhe_m, ende_m, smoothstep(0.0, 1.0, t / RAUS)), 0]
	t -= RAUS
	if t < HALTEN:
		return [ende_m, 1]
	t -= HALTEN
	return [lerpf(ende_m, ruhe_m, smoothstep(0.0, 1.0, t / ZURUECK)), 2 if t < ZURUECK else 3]


func bild(delta: float) -> void:
	var km := _kopf_m()
	if km[1] == 3:
		start = -1.0
		teil_ = -1
		km = [ruhe_m, -1]
		_schal()
	var ich := naechster(13.0)
	if start < 0.0 and ich == Vector3.INF:
		gruss = false
		if fmod(uhr, 0.1) > delta:   # niemand da: sie atmet nur noch gemächlich
			return
	var eng: float = 1.0 + (0.05 * sin(uhr * 5.0) if km[1] == 1 else 0.018 * sin(uhr * 1.7))
	for i in GLIEDER:
		var m: float = km[0] - 0.45 - i * ABST
		var p := _bei(m)
		var d := (_bei(m + 0.3) - _bei(m - 0.3)).normalized()
		var r: float = DICK * eng * (1.0 - 0.72 * smoothstep(0.62, 1.0, float(i) / GLIEDER)) * (1.0 + 0.03 * sin(uhr * 2.0 - i * 0.5))
		if m < 0.0:
			p = linie[0]
			r = 0.01
		var b := Basis.looking_at(d if d.length() > 0.5 else Vector3.FORWARD, Vector3.UP).scaled(Vector3.ONE * r)
		body[i % 2].set_instance_transform(i / 2, Transform3D(b, p))
		if i < 6:   # je zwei Schalringe auf den ersten Gliedern
			for h in 2:
				var k := i * 2 + h
				if k < schal.size() and schal[k].visible:
					var ms := m + 0.14 - h * 0.27
					schal[k].position = _bei(ms)
					schal[k].basis = Basis.looking_at(d, Vector3.UP).scaled(Vector3.ONE * 0.57)
	var vorn: Vector3 = (_bei(km[0] + 0.1) - _bei(km[0] - 0.4)).normalized()
	var hin := vorn
	if km[1] == 1:
		hin = (mitte + Vector3(0, 1.45, 0) - _bei(km[0])).normalized()
	elif km[1] == -1:
		hin = Vector3(0.35 * sin(uhr * 0.5), 0.05 * sin(uhr * 0.9), -1).normalized()
		if ich != Vector3.INF:
			hin = (ich + Vector3(0, 1.3, 0) - kopf.position).normalized()
	var ziel := Basis.looking_at(hin, Vector3.UP)
	kopf.basis = Basis(kopf.basis.get_rotation_quaternion().slerp(ziel.get_rotation_quaternion(), minf(1.0, delta * 5.0))).scaled(Vector3.ONE * 0.62)
	kopf.position = _bei(km[0]) + Vector3(0, 0.12 * sin(uhr * 1.3) + (0.35 if km[1] == -1 else (0.5 if km[1] == 1 else 0.0)), 0)
	lid.visible = km[1] == 1 or fmod(uhr, 4.7) < 0.15 or (km[1] == -1 and ich == Vector3.INF)
	zunge.scale.z = maxf(0.05, sin(uhr * 9.0)) if fmod(uhr, 3.1) < 0.7 else 0.05
	schal_ende.position = _bei(km[0] - 0.5) + kopf.basis.orthonormalized() * Vector3(0.4, 0.05, 0)
	schal_ende.rotation.z = 0.12 * sin(uhr * 2.0)
	if start < 0.0:
		if ich != Vector3.INF and not gruss and ich.length() < 9.0:
			gruss = true
			sagen(HALLO[randi() % HALLO.size()], NEST + Vector3(0, 3.0, -0.6), 5.0)
			ton("schnurr", NEST, -2.0, 0.6)
		return
	_ablauf(km[1], delta)


func _ablauf(n: int, delta: float) -> void:
	var lp = main.local_player
	var drin_ich: bool = main._my_id() in dabei
	if n != teil_:
		teil_ = n
		if n == 1:
			sagen(DRUECK[int(start) % DRUECK.size()], mitte + Vector3(0, 3.0, 0), 4.5)
			ton("schnurr", mitte, 2.0, 0.55)
			ton("quiek", mitte, -3.0, 1.2)
			if drin_ich:
				lp.shake(0.12)
		elif n == 2:
			sagen(PIEP[int(start) % PIEP.size()], mitte + Vector3(0, 3.0, 0), 4.0)
			piep = 0.0
	if n == 1 and fmod(uhr, 0.5) < delta:
		main.chips(wo(mitte + Vector3(randf_range(-1, 1), 1.9, randf_range(-1, 1))), Color(1.0, 0.45, 0.6), 5)
	if n == 1 and fmod(uhr, 1.6) < delta:
		ton("herz", mitte, -4.0, 0.9)
	if n == 2:
		piep -= delta
		if piep <= 0.0:
			piep = 0.75
			ton("ping", _bei(_kopf_m()[0]), -4.0, 0.7)
	# wer eingewickelt ist, bleibt weich in der Mitte. Springen geht immer
	if drin_ich and n in [0, 1] and lp.ride_t < 0.0:
		var weg_: Vector3 = mitte - ich_hier()
		weg_.y = 0.0
		if weg_.length() > weite - 1.05 and weg_.length() < weite + 2.0:
			lp.push = node.global_basis * weg_.normalized() * 2.4


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	belegt = maxf(0.0, belegt - delta)


func tat(s: int, _i: int) -> void:
	if belegt > 0.0 or main._player(s) == null:
		return
	var vorn: Vector3 = main._player(s).global_position
	var wer: Array = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(vorn)) < 3.4)
	var m := Vector3.ZERO
	for p in wer:
		m += node.global_transform.affine_inverse() * p.global_position
	m /= maxi(wer.size(), 1)
	m = Vector3(clampf(m.x, -1.6, 1.6), 0, clampf(m.z, -3.6, -2.9))
	var r := minf(2.0, 1.45 + 0.2 * (wer.size() - 1))
	belegt = RAUS + HALTEN + ZURUECK + 1.0
	melde("kuschel", [m, r, wer.map(func(p): return p.peer_id)])
	var tag := int(main.draussen.klima.tage())
	if x("d") != tag + 1:
		merke("d", tag + 1)
		if x("k") < RINGE:
			merke("k", x("k") + 1)
			if x("k") == RINGE:
				main._send_team(0, "Kordulas Schal ist fertig! Zwölf Ringe, einer für jeden Kuscheltag. Sie will ihn nie wieder ausziehen.")
	lohn(wer, "harz", 3, "Kordula drückt dir zum Abschied etwas in die Hand. Wo hatte sie das nur?")


func fx(was: String, d: Array) -> void:
	if was == "kuschel":
		mitte = d[0]
		weite = d[1]
		dabei = d[2]
		_linie(mitte, weite)
		start = uhr
		teil_ = -1
		ton("raschel", NEST, 0.0, 0.8)
		sagen("Jaaa! Kussscheln! Gansss ssstill halten!", NEST + Vector3(0, 3.0, -0.6), 3.0)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["kopf"] if drin and start < 0.0 and fk.schaut(wo(kopf.position), 5.6, 0.75) else []


func prompt(_t: Array) -> String:
	return "[E] Mit Kordula kuscheln"


func use(_t: Array) -> void:
	will()


func tier_liste() -> Array:
	return [["kordula", kopf, 2.0, "schlange", "Kordula", kopf]] if drin else []


func tier_von(_t: Array) -> String:
	return "kordula"


func probe() -> Array:
	var f := []
	if ruhe_m < GLIEDER * ABST - 1.0 or ende_m - ruhe_m < GLIEDER * ABST * 0.8:
		f.append("schlange: Weg %.1f + %.1f m, Leib %.1f m" % [ruhe_m, ende_m - ruhe_m, GLIEDER * ABST])
	main.local_player.global_position = wo(Vector3(0, 0.2, -3.0))
	tat(1, 0)
	if x("k") != 1 or belegt <= 0.0 or fk.heute_n(1, "fern_schlange") != 1:
		f.append("schlange: Ring %d" % x("k"))
	belegt = 0.0
	tat(1, 0)
	if x("k") != 1:
		f.append("schlange: zwei Ringe an einem Tag")
	if start < 0.0:
		f.append("schlange kuschelt nicht")
	for t in [1.0, RAUS + 1.0, RAUS + HALTEN + 1.0, RAUS + HALTEN + ZURUECK + 0.1]:
		start = uhr - t
		bild(0.05)
	if start >= 0.0:
		f.append("schlange kommt nicht zurück ins Nest")
	belegt = 0.0
	return f


func bilder() -> Array:
	return [["schlange", Vector3(2.6, 0.0, -5.6), Vector3(0, 0, 2.0), 0.45, Callable(), 0.0],
		["schlange_kuscheln", Vector3(3.6, 0.6, -7.4), Vector3(0, 0, -2.6), 0.45, func():
			merke("k", 7)
			melde("kuschel", [Vector3(0, 0, -3.2), 1.6, []])
			_schal()
			await get_tree().create_timer(RAUS + 1.4).timeout, 0.0]]
