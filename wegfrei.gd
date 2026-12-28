extends RefCounted
## Runde 209: ab Zone 19 wuchsen dicke Stämme in die Trampelpfade. Dort laufen die Pfade schräg nach außen, deshalb sind 2,4 m im Kreis
## gemessen quer zum Pfad oft nur einer, und ein dicker Stamm ist mit seinen Wurzeln über 3 m breit.
## Läuft einmal nach dem Pflanzen: wer den Pfad verengt, wird dünner und rückt zur Seite. Nummern, Anzahl und Reihenfolge der Bäume bleiben
## (Netz und Spielstand meinen Bäume nach Nummer), das Ergebnis steckt in baeume.bin.

const KOPFHOEHLE := preload("res://kopfhoehle.gd")
const AB_ZONE := 6          # vorher sind die Stämme dünn genug, dort bleibt alles, wie es war
const FREI := 1.8           # m von der Wegmitte bis zum Fuß des Stamms
const FUSS := 1.5           # die Wurzeln sind bis zu so viel breiter als der Stamm (models/baeume.glb)


## [Abstand quer zum nächsten Pfad mit Vorzeichen, Richtung quer (weg vom Pfad bei +), Richtung längs]
static func quer(main: Node, p: Vector3) -> Array:
	var r: float = main._eucl_c(p)
	var a := atan2(p.z - main.CENTER.z, p.x - main.CENTER.x)
	var best := [1e9, Vector3.ZERO, Vector3.ZERO]
	for k in main.TRAILS:
		var bogen: float = wrapf(a - main.trail_angle(k, r), -PI, PI) * r
		var steig: float = r * (main.trail_angle(k, r + 0.5) - main.trail_angle(k, r - 0.5))
		var ab := bogen / sqrt(1.0 + steig * steig)
		if absf(ab) < absf(best[0]):
			var n := (Vector3(-sin(a), 0, cos(a)) - steig * Vector3(cos(a), 0, sin(a))).normalized()
			best = [ab, n, Vector3(-n.z, 0, n.x)]
	return best


## Punkt genau auf dem Pfad k, etwa bei Zonen-Maß r (wie main.ZR)
static func auf_pfad(main: Node, k: int, r: float) -> Vector3:
	var a: float = main.trail_angle(k, r)
	for i in 3:
		a = main.trail_angle(k, main._eucl_c(main._at_q(a, r)))
	var p: Vector3 = main._at_q(a, r)
	for i in 2:
		var q := quer(main, p)
		p -= q[1] * q[0]
	return p


static func raeumen(main: Node) -> void:
	var schritte := []  # [längs, weiter weg], die kleinste Bewegung zuerst
	for l in 49:
		for w in 9:
			schritte.append([(l - 24) * 0.5, w * 0.4])
	for i in main.trees_base:
		var z: int = main.t_zone[i]
		if z < AB_ZONE or z > main.MAX_ZONE:
			continue
		var p: Vector3 = main.tree_pos(i)
		if not main._on_trail(p, 14.0):
			continue
		var q := quer(main, p)
		if absf(q[0]) >= _soll(main, z, main.t_size[i]):
			continue
		var neu := [p, 0]
		for s in range(main.t_size[i], -1, -1):  # dicke Bäume nur ein kleines Stück schieben, sonst dünner werden
			var soll := _soll(main, z, s)
			var los: Array = schritte.map(func(e): return [e[0], maxf(0.0, soll + e[1] - absf(q[0]))]).filter(func(e): return Vector2(e[0], e[1]).length() < (12.0 if s == 0 else 1.2))
			los.sort_custom(func(a, b): return Vector2(a[0], a[1]).length_squared() < Vector2(b[0], b[1]).length_squared())
			var gut := Vector3.INF
			for e in los:
				var c: Vector3 = p + q[1] * (signf(q[0]) * e[1]) + q[2] * e[0]
				if _passt(main, i, c, z, s, soll):
					gut = c
					break
			if gut != Vector3.INF:
				neu = [gut, s]
				break
		_setzen(main, i, neu[0], neu[1])
	var th: Array = main.LP.PLAN["Schattentheater"]  # Update 213: auch hier ziehen sie um, Nummern bleiben
	for i in main.trees_base:
		if main.t_zone[i] == 1 and main.LP._drin(th, main.tree_pos(i), 1.5):
			_umziehen(main, i)
	for i in main.trees_base:  # Update 218: Eingang der Kopfüber-Höhle
		if main.t_zone[i] == KOPFHOEHLE.ZONE and KOPFHOEHLE.im_platz(main.tree_pos(i), main._base_r(KOPFHOEHLE.ZONE) * main.SIZE_R[main.t_size[i]] * 1.25):
			_umziehen(main, i)
	for o in main.draussen.blick.orte():  # Platz für den Blickfang: diese Bäume ziehen in die nächste Lücke um
		for i in main.draussen.blick.im_platz(o):
			_umziehen(main, i)


static func _umziehen(main: Node, i: int) -> void:
	var z: int = main.t_zone[i]
	var p: Vector3 = main.tree_pos(i)
	for ring in range(1, 80):
		for s in range(main.t_size[i], -1, -1):
			for w in 24:
				var c := p + Vector3(cos(w * TAU / 24.0), 0, sin(w * TAU / 24.0)) * ring
				if main.zone_at(c) == z and _passt(main, i, c, z, s, _soll(main, z, s)):
					_setzen(main, i, c, s)
					return


## Runde 211: main._at_q trifft außen den Zonenrand nicht genau, dort blieben Streifen von bis zu 60 m ohne Baum. Wo sein Raster nicht
## hinkommt, wachsen hier die fehlenden Bäume, so dicht wie überall sonst.
static func rand_fuellen(main: Node) -> void:
	const WINKEL := 1440
	var rng := RandomNumberGenerator.new()
	rng.seed = 211
	var luecken := FastNoiseLite.new()  # wie in main._baeume_rechnen
	luecken.seed = 4
	luecken.frequency = 0.035
	for z in range(1, main.MAX_ZONE + 1):
		var innen := PackedFloat32Array()  # von hier ...
		var aussen := PackedFloat32Array()  # ... bis hier stehen schon welche
		for w in WINKEL:
			innen.append(main._dist_c(main._at_q(w * TAU / WINKEL, main.ZR[z - 1])))
			aussen.append(main._dist_c(main._at_q(w * TAU / WINKEL, main.ZR[z])))
		var g: float = maxf(2.3, main._base_r(z) * main.SIZE_R[2] * 2.0 + 1.2)
		var rr: float = main.ZR[z - 1] + g * 0.5
		while rr < main.ZR[z]:
			var n := int(TAU * rr / g)
			for k in n:
				var a := TAU * k / n
				var w := int(a / TAU * WINKEL)
				if rr > innen[w] and rr < aussen[w]:
					continue
				var p: Vector3 = main.grenze(a, rr)
				var roll := rng.randf()
				if roll < 0.06 or luecken.get_noise_2d(p.x, p.z) > 0.5 or main._meadow(p):
					continue
				var s := 0 if roll < 0.58 else (1 if roll < 0.88 else 2)
				if _passt(main, -1, p, z, s, _soll(main, z, s)):
					main._add_tree(p, z, s, rng.randf() * TAU)
			rr += g


static func _soll(main: Node, z: int, s: int) -> float:
	return main._base_r(z) * main.SIZE_R[s] * FUSS + FREI


static func _passt(main: Node, i: int, c: Vector3, z: int, s: int, soll: float) -> bool:
	if absf(quer(main, c)[0]) < soll - 0.05:
		return false
	var r: float = main._base_r(z) * main.SIZE_R[s]
	var key: Vector2i = Vector2i(floori(c.x / main.CHUNK), floori(c.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for j in main.chunk_trees.get(key + Vector2i(dx, dz), []):
				if j != i and main.t_pos[j].distance_to(Vector2(c.x, c.z)) < r + main._base_r(main.t_zone[j]) * main.SIZE_R[main.t_size[j]] + 0.1:
					return false
	return not main._blocked(c, z) and not main.draussen.frei_halten(c) and not main.draussen.blick.frei_halten(c, r * 1.25) and not KOPFHOEHLE.im_platz(c, r * 1.25)


static func _setzen(main: Node, i: int, p: Vector3, s: int) -> void:
	var alt: Vector2i = main._chunk_of(i)
	main.t_pos[i] = Vector2(p.x, p.z)
	main.t_size[i] = s
	main.t_hp[i] = main.tree_max_hp(i)
	var neu: Vector2i = main._chunk_of(i)
	if neu != alt:
		var l: PackedInt32Array = main.chunk_trees[alt]
		l.remove_at(l.find(i))
		main.chunk_trees[alt] = l
		if not main.chunk_trees.has(neu):
			main.chunk_trees[neu] = PackedInt32Array()
		main.chunk_trees[neu].append(i)


## Kleinste freie Breite je Zone: {Zone: [Stamm, mit Wurzeln]}. Wie breit ist der Weg zwischen dem engsten linken und rechten Baum auf 6 m Länge?
static func messen(main: Node) -> Dictionary:
	var je := {}  # Zone -> {Weg und Stück: [links, rechts, links mit Wurzeln, rechts mit Wurzeln]}
	for i in main.trees_base:
		var z: int = main.t_zone[i]
		var p: Vector3 = main.tree_pos(i)
		if z < 1 or z > main.MAX_ZONE or not main._on_trail(p, 20.0):
			continue
		var q := quer(main, p)
		if absf(q[0]) > 9.0:
			continue
		var w := roundi((atan2(p.z - main.CENTER.z, p.x - main.CENTER.x) - main.trail_angle(0, main._eucl_c(p))) / (TAU / main.TRAILS))
		var r: float = main._base_r(z) * main.SIZE_R[main.t_size[i]]
		for d in 2:  # versetzte Stücke, damit kein Paar zwischen zwei Stücke fällt
			var key := Vector3i(posmod(w, main.TRAILS), floori(main._eucl_c(p) / 6.0 + d * 0.5), d)
			if not je.has(z):
				je[z] = {}
			var e: Array = je[z].get(key, [5.0, 5.0, 5.0, 5.0])
			var s := 0 if q[0] < 0.0 else 1
			e[s] = minf(e[s], absf(q[0]) - r)
			e[s + 2] = minf(e[s + 2], absf(q[0]) - r * FUSS)
			je[z][key] = e
	var out := {}
	for z in je:
		out[z] = [INF, INF]
		for e in je[z].values():
			out[z] = [minf(out[z][0], e[0] + e[1]), minf(out[z][1], e[2] + e[3])]
	return out
