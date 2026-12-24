extends "res://spaet_ding.gd"
## Update 149, Zone 14: das vergessene Ahorn-Sägewerk. Zahnrad, Riemen und Sägeblatt liegen in der Nähe im Laub.
## Finden, einsetzen, Hebel ziehen: die Windflügel drehen sich, und das Team sägt hier fünf Stämme auf einmal zu Brettern (+25 % Preis).
## Stand: prog.spaet.saege = [Zahnrad, Riemen, Blatt, läuft], je Teil 0 verloren / 1 gefunden / 2 eingebaut.

const TEILE := [["SaegeRad", "Zahnrad"], ["SaegeRiemen", "Riemen"], ["SaegeBlatt", "Sägeblatt"]]
const SITZ := [Vector3(-1.2, 3.0, -1.05), Vector3(-1.2, 3.0, -1.32), Vector3(3.6, 1.25, -0.2)]
const HEBEL := Vector3(0.4, 0.0, -2.3)
const EINSATZ := Vector3(1.4, 1.3, -1.7)
const PREIS := 1.25
const STAEMME := 5

var fluegel: Node3D
var teile: Array = [null, null, null]     # eingebaut
var fund: Array = [null, null, null]      # im Laub
var hebel: Node3D
var wagen: Node3D
var stamm: Node3D
var bretter: Node3D
var schwung := 0.0                        # 0..1: die Mühle läuft an
var saegt := -1.0                         # 0..1 Animation
var spaene: CPUParticles3D
var ruf := 0.0
var _funde: Array = []


func st() -> Array:
	return main.prog.get("spaet", {}).get("saege", [0, 0, 0, 0])


## Hier liegen die drei Teile (für alle gleich): frei von allem, 16 bis 34 m weg
func funde() -> Array:
	if not _funde.is_empty():
		return _funde
	var rng := RandomNumberGenerator.new()
	rng.seed = 1414
	for i in 3:
		var ok := false
		for v in 160:
			var w := deg_to_rad(120.0 * i + 30.0) + rng.randf_range(-0.9, 0.9)
			var p := mitte() + Vector3(cos(w), 0, sin(w)) * rng.randf_range(16.0, 26.0 + v * 0.06)
			if main.funktionen.zonenleute._frei(p, 1.4, z) and _ohne_baum(p):
				_funde.append(p)
				ok = true
				break
		if not ok:  # zur Not in der eigenen Lichtung
			_funde.append(welt(P(100.0 + 80.0 * i, 10.5)))
	return _funde


func _ohne_baum(p: Vector3) -> bool:
	for i in main.t_pos.size():
		if main.t_pos[i].distance_to(Vector2(p.x, p.z)) < main.tree_r(i) + 1.6:
			return false
	return true


func bauen() -> void:
	teil("Saegewerk")
	teil("SaegeSockel", HEBEL)
	hebel = teil("SaegeHebel", HEBEL + Vector3(0, 0.6, 0))
	fluegel = teil("SaegeFluegel", Vector3(-2.61, 7.75, -1.85))
	wagen = Node3D.new()
	node.add_child(wagen)
	teil("SaegeWagen", Vector3.ZERO, 0.0, wagen)
	stamm = teil("SaegeStamm", Vector3(0, 0.5, 0), 0.0, wagen)
	bretter = teil("SaegeBretter", Vector3(6.4, 0.5, 1.7))
	for i in 3:
		teile[i] = teil(TEILE[i][0], SITZ[i])
		var n := Node3D.new()
		node.add_child(n)
		n.global_position = funde()[i]
		fund[i] = n
		if i == 1:  # der Riemen liegt flach
			var r := teil("SaegeRiemen", Vector3(-1.6, 0.18, -0.8), 0.4, n)
			r.rotation.x = -PI / 2
			r.scale = Vector3.ONE * 0.7
		else:
			var m := teil(TEILE[i][0], Vector3(0, 0.45, 0), 0.6, n)
			m.rotation.x = -0.95
		staub(Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.5), 7, 1.6, Vector3(0, 0.7, 0), 0.7, 0.07, 0.0, n)
		licht(Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.5), 5.0, 1.8, false, n)
	spaene = staub(SITZ[2] + Vector3(0, 0.1, 0.3), Color(0.95, 0.78, 0.45), 40, 0.7, Vector3(0.8, 2.2, 1.6), 0.12, 0.08, 8.0)
	spaene.emitting = false
	rohr(2.75, 9.0, Vector3(-3, 0, 1))
	kiste(Vector3(8.0, 0.5, 4.2), Vector3(3.6, 0.25, 0.5))
	kiste(Vector3(2.2, 0.12, 4.2), Vector3(8.55, 0.22, 0.5), null, Vector3(0, 0, -0.24))  # Rampe rechts
	kiste(Vector3(6.4, 0.9, 1.0), Vector3(3.9, 0.7, -0.2))
	rohr(0.35, 1.2, HEBEL)
	licht(Vector3(3.6, 3.2, 0.6), Color(1.0, 0.78, 0.45), 10.0, 2.4)
	licht(Vector3(-2.6, 3.4, -2.6), Color(1.0, 0.7, 0.35), 8.0, 1.8)
	schwung = 1.0 if int(st()[3]) else 0.0


func zeigen() -> void:
	var a := st()
	for i in 3:
		teile[i].visible = int(a[i]) == 2
		fund[i].visible = int(a[i]) == 0
	stamm.visible = saegt >= 0.0 or int(a[3]) == 0
	bretter.visible = int(a[3]) == 1


func nah(delta: float) -> void:
	var an_ := int(st()[3]) == 1
	schwung = move_toward(schwung, 1.0 if an_ else 0.0, delta * 0.16)
	hebel.rotation.x = lerpf(-0.7, 0.7, smoothstep(0.0, 0.12, schwung))
	fluegel.rotation.z += delta * 1.3 * schwung
	teile[0].rotation.z -= delta * 1.9 * schwung
	teile[2].rotation.z -= delta * 13.0 * schwung
	ruf -= delta
	if ruf <= 0.0:
		ruf = 2.6 if an_ else 6.0
		if an_:
			ton("ratter", welt(SITZ[0]), -9.0, 0.7)
		else:
			ton("creak", welt(Vector3(0, 5, 0)), -10.0, 0.7)
			for i in 3:
				if int(st()[i]) == 0:
					ton("z_kling", funde()[i], -7.0)
	if saegt >= 0.0:
		saegt += delta / 5.0
		stamm.visible = saegt < 0.8
		an(spaene, saegt > 0.12 and saegt < 0.8)
		wagen.position = Vector3(lerpf(1.2, 6.2, smoothstep(0.05, 0.8, saegt)) if saegt < 0.82 else lerpf(6.2, 1.2, smoothstep(0.82, 1.0, saegt)), 0.8, -0.2)
		if fmod(saegt * 5.0, 1.1) < delta and saegt < 0.8:
			ton("saege_heult", welt(SITZ[2]), -5.0, randf_range(0.9, 1.05))
		if saegt >= 1.0:
			saegt = -1.0
	else:
		wagen.position = Vector3(1.2, 0.8, -0.2)
		an(spaene, false)


func bitte(p: int, was: String, i: int) -> void:
	var a: Array = st().duplicate()
	if was == "fund" and i >= 0 and i < 3 and int(a[i]) == 0 and bei(p, funde()[i], 5.0):
		a[i] = 1
		_merken(a)
		main._send_team(0, "%s hat etwas im Laub gefunden: %s! Das gehört zum alten Sägewerk." % [main._pname(p), tr(TEILE[i][1])])
		sp.fx.rpc(z, "fund", [i])
	elif was == "rein" and bei(p, welt(EINSATZ), 7.0):
		for t in 3:
			if int(a[t]) == 1:
				a[t] = 2
				_merken(a)
				sp.fx.rpc(z, "rein", [t])
				return
	elif was == "hebel" and int(a[3]) == 0 and a.slice(0, 3).all(func(x): return int(x) == 2) and bei(p, welt(HEBEL), 6.0):
		a[3] = 1
		var m: float = 60.0 * main.zone_value(z) * main.mill_mult()
		print("MP spaet_saege.gd:152 ", main.money)
		main.money += m
		_merken(a)
		main._give(p, "harz", 2)
		main._send_team(0, "Das Ahorn-Sägewerk läuft wieder! +%s Geld fürs Team" % main.fmt(m))
		sp.fx.rpc(z, "laeuft", [])
	elif was == "saegen" and int(a[3]) == 1 and bei(p, welt(EINSATZ), 7.0):
		_saegen(p)


func _merken(a: Array) -> void:
	daten()["saege"] = a
	main.sync_prog.rpc(main.prog)


## Host: getragene Stämme werden Bretter und gleich verkauft. Einmal am Tag der ganze Rucksack, danach fünf auf einmal
func _saegen(p: int) -> void:
	var l: Array = main.carry_list.get(p, [])
	if l.is_empty():
		main._tell(p, "Du trägst kein Holz. Die Säge summt und wartet.")
		return
	var wert := 0.0
	var n := l.size() if main.funktionen.heute_frei(p, "saege", 1) else mini(STAEMME, l.size())
	main.funktionen.heute_plus(p, "saege")
	main.sync_prog.rpc(main.prog)
	for x in l.slice(0, n):
		wert += float(x[1]) * main.market_f(int(x[0]))
	main._set_carry_list(p, l.slice(n))
	var geld: float = wert * PREIS * main.sell_mult(p)
	print("MP spaet_saege.gd:180 ", main.money)
	main.money += geld
	main._stat(p, "geld", geld)
	main._stat(p, "holz", n)
	main._record("verkauf", geld, p)
	main.prog_event("holz", float(n))
	main._send_team(0, "%s hat %d Stämme zu Brettern gesägt: +%s Geld" % [main._pname(p), n, main.fmt(geld)])
	sp.fx.rpc(z, "saegen", [])


func fx(was: String, d: Array) -> void:
	match was:
		"fund":
			ton("fanfare", funde()[d[0]], -2.0, 1.2)
			if not headless:
				main.chips(funde()[d[0]] + Vector3(0, 0.6, 0), Color(0.9, 0.5, 0.2), 24)
		"rein":
			ton("kette", welt(SITZ[d[0]]), 4.0, 1.0)
			ton("bumm", welt(SITZ[d[0]]), -6.0, 1.4)
		"laeuft":
			ton("creak", welt(Vector3(0, 6, 0)), 5.0, 0.6)
			ton("fanfare", welt(SITZ[2]), 2.0)
			if not headless:
				for i in 5:
					main.chips(welt(Vector3(randf_range(-4, 4), randf_range(4, 9), -2)), [Color(0.9, 0.35, 0.12), Color(1.0, 0.7, 0.2)][i % 2], 30)
				main.confetti_at(welt(Vector3(3, 3, -2)))
		"saegen":
			saegt = 0.0
			ton("rumpel", welt(SITZ[2]), -4.0, 1.4)
	if node:
		zeigen()


func target() -> Array:
	var a := st()
	for i in 3:
		if int(a[i]) == 0 and schaut(funde()[i] + Vector3(0, 0.4, 0), 3.4, 0.7):
			return ["fund", i]
	if int(a[3]) == 1:
		return ["saegen"] if saegt < 0.0 and schaut(welt(EINSATZ), 4.2, 0.72) else []
	if a.slice(0, 3).all(func(x): return int(x) == 2):
		return ["hebel"] if schaut(welt(HEBEL + Vector3(0, 1.2, 0)), 3.4, 0.7) else []
	if schaut(welt(EINSATZ), 4.6, 0.7):
		return ["rein"] if a.slice(0, 3).any(func(x): return int(x) == 1) else ["fehlt"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"fund":
			return "[E] %s aus dem Laub ziehen" % tr(TEILE[t[1]][1])
		"hebel":
			return "[E] Den Hebel umlegen"
		"saegen":
			if main.funktionen.heute_frei(main._my_id(), "saege", 1):
				return "[E] Den ganzen Rucksack zu Brettern sägen (+25 % Preis, einmal am Tag)"
			return "[E] Fünf Stämme zu Brettern sägen (+25 % Preis)"
		"rein":
			for i in 3:
				if int(st()[i]) == 1:
					return "[E] %s einsetzen" % tr(TEILE[i][1])
	var w := []
	for i in 3:
		if int(st()[i]) == 0:
			w.append(tr(TEILE[i][1]))
	return tr("[E] Hier fehlt etwas: %s. Der Vogel weiß, wo.") % ", ".join(w)


func use(t: Array) -> void:
	if t[0] == "fehlt":
		for i in 3:
			if int(st()[i]) == 0:
				main.funktionen.wegvogel.zeig(funde()[i])
				return
	else:
		sp.req.rpc_id(1, z, t[0], t[1] if t.size() > 1 else 0)


func selbsttest() -> Array:
	var f := []
	for i in 3:
		var p: Vector3 = funde()[i]
		if main.zone_at(p) != z or p.distance_to(mitte()) > 45.0 or main._on_trail(p, 1.5) or not _ohne_baum(p):
			f.append("spaet säge fund %d %s" % [i, str(p)])
	daten()["saege"] = [2, 2, 2, 1]
	var alt: Array = main.carry_list.get(1, []).duplicate(true)
	var geld: float = main.money
	main._set_carry_list(1, [[14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0]])
	var limit: Dictionary = main.prog.get("tag_limit", {})
	main.prog.erase("tag_limit")
	_saegen(1)
	if not main.carry_list[1].is_empty():
		f.append("spaet säge: erster Gang nimmt nicht den ganzen Rucksack")
	main._set_carry_list(1, [[14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0], [14, 10.0]])
	geld = main.money
	_saegen(1)
	main.prog["tag_limit"] = limit
	var soll: float = 50.0 * main.market_f(14) * PREIS * main.sell_mult(1)
	if main.carry_list[1].size() != 2 or absf(main.money - geld - soll) > soll * 0.001 + 0.01:
		f.append("spaet säge verkauf %d %.2f/%.2f" % [main.carry_list[1].size(), main.money - geld, soll])
	main._set_carry_list(1, alt)
	print("MP spaet_saege.gd:280 ", main.money)
	main.money = geld
	main.prog.spaet.erase("saege")
	saegt = -1.0
	return f


func bilder() -> Array:
	return [
		["", 0.45, Vector3(1.5, 0.2, -14.0), Vector3(0, 4.0, 0), 0.12],
		["_fund", 0.45, Vector3.ZERO, Vector3.ZERO, 0.0, _beim_fund, 1],
		["_laeuft", 0.45, Vector3(6.0, 0.2, -11.0), Vector3(1.5, 3.0, 0), 0.08, _an],
		["_n", 0.0, Vector3(6.0, 0.2, -11.0), Vector3(1.5, 3.0, 0), 0.08],
	]


func _beim_fund() -> void:
	var p: Vector3 = funde()[0]
	main._pose(p + (mitte() - p).normalized() * 3.0, p, -0.35)


func _an() -> void:
	daten()["saege"] = [2, 2, 2, 1]
	schwung = 1.0
	saegt = 0.35
	zeigen()
