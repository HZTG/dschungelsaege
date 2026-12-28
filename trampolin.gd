extends "res://waldding.gd"
## Update 168 "Trampolin-Pilze": Riesenbäume in drei Zonen mit flachen Ästen. Vor dem Stamm und auf jedem Ast wächst ein roter Pilz.
## Wer draufläuft oder draufspringt, fliegt im hohen Bogen auf den nächsten Ast. Ganz oben liegt ein Nest mit einem Fund (einmal je Baum und Welt).
## Fahrt wie Floß und Lore: main._ride_start("pilz"), player.gd fragt fahrt_pos. Maße wie ASTE in art/waldneu.py.

const ZONEN := [4, 9, 15]
const R := 7.0
const ASTE := [[20.0, 7.5], [150.0, 15.0], [275.0, 22.5]]
const PILZ_R := 5.7          # so weit außen sitzt der Pilz auf dem Ast
const LANDE_R := 3.1         # und hier landet man
const BODEN := Vector3(-1.9, 0, -4.6)
const LOHN := 14.0
const FUNDE := ["Im Nest liegt ein silberner Löffel. Die Vögel essen wohl Suppe.", "Im Nest liegt Opas verlorener Hosenknopf.", "Im Nest liegt eine kleine Glocke. Sie klingelt noch."]

var knoten := {}             # Zone -> Node3D
var kappen := {}             # Zone -> [4 Kappen]
var pause := 0.0
var flug: Array = []         # [von, nach, Scheitel]


static func P(w: float, r: float, h := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, h, -cos(deg_to_rad(w)) * r)


func xf(z: int) -> Transform3D:
	var o: Dictionary = n.platz(z, R)
	return Transform3D(Basis(Vector3.UP, o.ry), o.p)


func pilz(i: int) -> Vector3:
	return BODEN if i == 0 else P(ASTE[i - 1][0], PILZ_R, ASTE[i - 1][1])


func nest() -> Vector3:
	return P(ASTE[2][0], 6.3, ASTE[2][1])


func takt(an: bool) -> void:
	for z in ZONEN:
		knoten[z] = ort_knoten(knoten.get(z), xf(z), an and z <= int(main.unlocked_zone), _bauen.bind(z))


func _bauen(k: Node3D, z: int) -> void:
	teil("TrampBaum", k)
	rohr(1.75, 28.0, k)
	for a in ASTE:
		var b := BoxShape3D.new()
		b.size = Vector3(3.0, 0.6, 6.6)
		form(b, k, Transform3D(Basis(Vector3.UP, -deg_to_rad(a[0])), P(a[0], 4.1, float(a[1]) - 0.3)))
	kappen[z] = []
	for i in 3:
		teil("TrampStiel", k, pilz(i))
		kappen[z].append(teil("TrampKappe", k, pilz(i) + Vector3(0, 0.55, 0)))
		rohr(0.55, 0.6, k, pilz(i))
	teil("TrampNest", k, nest())


func bild(delta: float) -> void:
	pause -= delta
	var lp = main.local_player
	if pause > 0.0 or headless or lp.ride_t >= 0.0 or main.overlay_kind != "":
		return
	for z in ZONEN:
		if knoten.get(z) == null:
			continue
		var p: Vector3 = xf(z).affine_inverse() * lp.global_position
		if absf(p.x) > 9.0 or absf(p.z) > 9.0:
			continue
		for i in 3:
			var q := pilz(i)
			if Vector2(p.x - q.x, p.z - q.z).length() < 1.65 and p.y > q.y - 0.4 and p.y < q.y + 2.2 and lp.velocity.y <= 0.5:
				_los(z, i)
				return


func _los(z: int, i: int) -> void:
	pause = 0.8
	var von: Vector3 = main.local_player.global_position
	var nach: Vector3 = xf(z) * P(ASTE[i][0], LANDE_R, float(ASTE[i][1]) + 0.1)
	flug = [von, nach, nach.y + 4.0]
	main._ride_start("pilz", von, nach, 1.9, 0.0)
	alle("sprung", [z, i])


## player.gd: Wurf-Bogen, außen um Ast und Stamm herum, damit niemand durch das Holz fliegt
func fahrt_pos(t: float) -> Vector3:
	var a: Vector3 = flug[0]
	var b: Vector3 = flug[1]
	var hoch: float = flug[2]
	var u := 0.62  # Anteil des Wegs bis zum Scheitel
	var y := lerpf(a.y, hoch, 1.0 - pow(1.0 - t / u, 2.0)) if t < u else lerpf(hoch, b.y, pow((t - u) / (1.0 - u), 2.0))
	var m := Vector3.ZERO
	var best := INF
	for z in ZONEN:
		if knoten.get(z) != null and xf(z).origin.distance_to(b) < best:
			best = xf(z).origin.distance_to(b)
			m = xf(z).origin
	var pa := Vector2(a.x - m.x, a.z - m.z)
	var pb := Vector2(b.x - m.x, b.z - m.z)
	var s := smoothstep(0.0, 1.0, t)
	var w: float = pa.angle() + wrapf(pb.angle() - pa.angle(), -PI, PI) * s
	var r := lerpf(pa.length(), pb.length(), s) + 6.4 * sin(PI * s)
	return Vector3(m.x + cos(w) * r, y, m.z + sin(w) * r)


## main.ride_done
func fahrt_ende() -> void:
	pause = 0.4
	ton("step_gras", null, 0.0, 0.8)
	main.chips(main.local_player.global_position, Color(0.5, 0.75, 0.3), 12)


func fx(was: String, dat: Array) -> void:
	var z: int = dat[0]
	if headless or knoten.get(z) == null:
		return
	if was == "sprung" and dat[1] in [0, 1, 2]:
		var k: Node3D = kappen[z][dat[1]]
		ton("boing", k.global_position, 2.0, 0.75 + 0.12 * int(dat[1]))
		main.chips(k.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.7), 16)
		var tw := k.create_tween()
		tw.tween_property(k, "scale", Vector3(1.35, 0.4, 1.35), 0.08)
		tw.tween_property(k, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _offen(z: int) -> bool:
	return not main.prog.get("wn", {}).get(id, {}).has(str(z))


func target() -> Array:
	for z in ZONEN:
		if knoten.get(z) != null and _offen(z) and ich().y > 18.0 and n.d.schaut(xf(z) * (nest() + Vector3(0, 0.3, 0)), 4.0, 0.75):
			return [z]
	return []


func prompt(_t: Array) -> String:
	return "[E] Ins Nest schauen"


func use(t: Array) -> void:
	will("nest", t[0])


func bitte(s: int, _was: String, z: int) -> void:
	if not z in ZONEN or z > int(main.unlocked_zone) or not _offen(z) or not bei(s, xf(z) * nest(), 6.0) or main._player(s).global_position.y < 18.0:
		return
	fach()[str(z)] = 1
	main._tell(s, FUNDE[ZONEN.find(z)] + " +%s Geld" % main.fmt(n.lohn(LOHN)))
	n.melden()


func spuerbar() -> Array:
	return ZONEN.filter(func(z): return da() and z <= int(main.unlocked_zone) and _offen(z)).map(func(z): return xf(z).origin)


func selbsttest() -> Array:
	var f := []
	for z in ZONEN:
		var o: Dictionary = n.platz(z, R)
		if n.enge(z, R) < -0.5 or main.zone_at(o.p) != z:
			f.append("pilze platz z%d frei %.1f" % [z, n.enge(z, R)])
		var k := Node3D.new()
		main.add_child(k)
		k.global_transform = xf(z)
		_bauen(k, z)
		knoten[z] = k
		for i in 3:  # der Bogen endet auf dem Ast und geht nie durch den Stamm
			var ziel: Vector3 = xf(z) * P(ASTE[i][0], LANDE_R, ASTE[i][1])
			flug = [xf(z) * pilz(i), ziel, ziel.y + 4.0]
			for s in 21:
				if main._flat(fahrt_pos(s / 20.0)).distance_to(xf(z).origin) < 2.6:
					f.append("pilze bogen z%d %d" % [z, i])
			if fahrt_pos(1.0).distance_to(ziel) > 0.3:
				f.append("pilze ziel z%d %d" % [z, i])
	var alt: Vector3 = ich()
	main.local_player.global_position = xf(4) * nest() + Vector3(0, 0.5, 0)
	var g0: float = main.money
	bitte(1, "nest", 4)
	var g1: float = main.money
	bitte(1, "nest", 4)
	if g1 <= g0 or main.money != g1:
		f.append("pilze lohn")
	main.local_player.global_position = alt
	for z in ZONEN:
		knoten[z].free()
	knoten.clear()
	return f


func bilder() -> Array:
	var hin := func(z: int, von: Vector3, nach: Vector3, neig: float) -> void:
		main._pose(xf(z) * von, xf(z) * nach, neig)
		await get_tree().create_timer(3.0).timeout
		main._pose(xf(z) * von, xf(z) * nach, neig)
	return [["unten", func(): await hin.call(4, Vector3(-4.5, 0, -10.5), Vector3(0, 0, 0), 0.32)],
		["ast", func(): await hin.call(4, P(20, 3.0, 7.6), P(20, 7), -0.25)],
		["nest", func(): await hin.call(9, P(275, 3.2, 22.6), P(275, 8), -0.45)]]
