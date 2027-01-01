extends "res://einfallort.gd"
## Update 168 (w_22) Sachen, die im Wald von allein passieren. Der Host sucht alle paar Minuten jemanden, der im Wald unterwegs ist, und stellt
## in der Nähe eine von 19 kleinen Szenen hin (die ersten fünf hier, alle weiteren in waldszenen.gd). Niemand sagt Bescheid, man hört sie nur und kommt zufällig vorbei. Keine Belohnung.
## Alle Szenen laufen auf jedem Rechner allein ab (Nummer, Ort, Drehung vom Host). Hier entstehen auch die vier neuen Klänge der Einfälle.

const PLATZ := AABB()
const PAUSE := [300.0, 540.0]
const MEHR := preload("res://waldszenen.gd")
const DAUER := [27.0, 14.0, 45.0, 34.0, 17.0]
const MERKT := 12                # so viele andere Szenen kommen erst, bevor sich eine wiederholt
const FROSCH := [[1.0, "Quak! Und los geht das große Rennen!"], [7.0, "Nummer 2 holt auf! Um einen ganzen Millimeter!"], [13.0, "Nummer 1 bleibt stehen. Sie isst ein Blatt. Was für ein Drama!"],
	[20.0, "Quak! Diese Geschwindigkeit! Mir wird schwindelig!"], [27.0, "Ziel! Beide gewinnen! Ich gehe erstmal schlafen."]]

var uhr := 200.0
var zuletzt: Array = []
var sz := {}                     # {nr, n, t, f: {...}, gesagt}


func offen() -> bool:
	return main.unlocked_zone >= 2


func bauen() -> void:
	if not headless:
		_klaenge()


# ---------------------------------------------------------------- Klänge

## Blech: Säge mit weichen Obertönen, Zittern und kleinem Anblasen. noten = [[Hz, Sekunden, Hz am Ende], ...]
static func blech(rate: int, noten: Array, weich: float, laut: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var ph := 0.0
	for n in noten:
		var l := int(rate * float(n[1]))
		for i in l:
			var t := float(i) / rate
			var u := float(i) / l
			var f: float = lerpf(n[0], n[2], u) * (1.0 + 0.012 * sin(t * 36.0) * minf(1.0, t * 5.0))
			ph = fmod(ph + TAU * f / rate, TAU * 64.0)
			var s := 0.0
			for h in range(1, 8):
				if f * h < rate * 0.45:
					s += sin(ph * h) / pow(h, weich)
			out.append(s * laut * minf(1.0, t * 40.0) * minf(1.0, (1.0 - u) * 9.0))
	return out


func _klaenge() -> void:
	var r := 22050
	main.sfx["ei_trompete"] = main._wav(blech(r, [[392.0, 0.18, 392.0], [494.0, 0.18, 480.0], [587.0, 0.2, 560.0], [523.0, 0.4, 610.0], [0.01, 0.1, 0.01], [440.0, 0.2, 430.0], [370.0, 0.5, 260.0]], 1.05, 0.2), r)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	uhr -= delta
	if uhr > 0.0:
		return
	uhr = 25.0
	var l := im_wald()
	if l.is_empty():
		return
	var p: Node = l.pick_random()
	var vor := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var o := stelle(p.global_position, 13.0, 20.0, 2.0, vor)
	if o == Vector3.INF:  # Update 216: im dichten Wald der ersten Zonen kam deshalb fast nie eine Szene
		o = fk.waldregie.buehne(p.global_position, 11.0, 19.0, 2.0, vor)
	if o == Vector3.INF:
		return
	var nr_ := naechste()
	if not main.ereignisse.darf("szene:%d" % nr_):
		zuletzt.pop_back()
		return
	uhr = randf_range(PAUSE[0], PAUSE[1])
	var zu: Vector3 = main._flat(p.global_position) - o
	szene_fx.rpc(nr_, o, atan2(-zu.x, -zu.z))


func anzahl() -> int:
	return DAUER.size() + MEHR.SZENEN.size()


func naechste() -> int:
	var nr_: int = main.ereignisse.waehle("szene", range(anzahl()).filter(func(i): return not i in zuletzt)).pick_random()
	zuletzt = (zuletzt + [nr_]).slice(-MERKT)
	return nr_


@rpc("authority", "call_local", "reliable")
func szene_fx(i: int, o: Vector3, ry: float) -> void:
	if headless or i < 0 or i >= anzahl() or main.local_player == null or main.local_player.global_position.distance_to(o) > 70.0:
		return
	_schluss()
	node = Node3D.new()
	main.add_child(node)
	node.position = o
	node.rotation.y = ry
	sz = {"nr": i, "t": 0.0, "f": {}, "gesagt": {}}
	var f: Dictionary = sz.f
	match i:
		0:
			f.a = FIG.bauen(main, node, "affe", Vector3(-1.0, 0, 0), -PI / 2)
			f.b = FIG.bauen(main, node, "affe", Vector3(1.0, 0, 0), PI / 2)
			f.banane = fk.teil(node, "fruechte", "Banane", Vector3(0, 0.9, 0), 0.0, 1.3)
			f.schnecke = modell("Schnecke", Vector3(0.9, 0, -2.2), node, 1.6)
			f.schnecke.rotation.y = -PI / 2 + PI
		1:
			f.ast = modell("AstBruch", Vector3(0, 6.5, 0), node, 1.2)
			f.eule = {"n": fk.teil(node, "tiere", "Eule", Vector3(1.6, 0.0, -0.4), 0.0, 1.6)}
			f.eule.n.visible = false
		2:
			f.a = FIG.bauen(main, node, "affe", Vector3.ZERO, PI)
			var tr_ := modell("Trompete", Vector3.ZERO, f.a.arm_r, 1.0)
			tr_.position = f.a.hand + Vector3(-0.2, 0.0, -0.05)
			tr_.rotation = Vector3(-1.4, 0, 0)
			f.trompete = tr_
			f.naechste = 0.6
			f.ertappt = 0.0
		3:
			for k in 2:
				var s := modell("Schnecke", Vector3(-1.6, 0, -0.5 + k * 0.9), node, 1.5)
				s.rotation.y = -PI / 2
				fk.schild(s, str(k + 1), Vector3(0, 0.72, 0), 60, Color(0.9, 0.2, 0.15) if k == 0 else Color(0.15, 0.35, 0.85)).billboard = BaseMaterial3D.BILLBOARD_ENABLED
				f["s%d" % k] = s
			f.frosch = {"n": fk.teil(node, "tiere", "Frosch", Vector3(0, 0, 1.4), 0.0, 2.6)}
			for x in [-1.6, 1.7]:
				fk.kiste(node, Vector3(0.06, 0.03, 1.9), Vector3(x, 0.015, 0), Color(0.95, 0.92, 0.85))
		4:
			f.f = fk.schwein.ferkel(node, Vector3.ZERO, 1.25)
		_:
			MEHR.bauen(self, i - DAUER.size(), f)


func _einmal(k: String, ab_: float) -> bool:
	if sz.t < ab_ or sz.gesagt.has(k):
		return false
	sz.gesagt[k] = true
	return true


func _schluss() -> void:
	if sz.is_empty():
		return
	main.chips(node.global_position + Vector3(0, 0.5, 0), Color(0.42, 0.6, 0.25), 18)
	node.queue_free()
	node = null
	sz = {}


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty() or not offen():
		return
	if multiplayer.is_server():
		_host(delta)
	if sz.is_empty():
		return
	sz.t += delta
	var t: float = sz.t
	var f: Dictionary = sz.f
	var mehr: int = int(sz.nr) - DAUER.size()
	if t > (float(DAUER[sz.nr]) if mehr < 0 else float(MEHR.SZENEN[mehr][1])):
		_schluss()
		return
	if mehr >= 0:
		MEHR.lauf(self, mehr, f, t, delta)
		return
	var o: Vector3 = node.global_position
	match int(sz.nr):
		0:
			var weg_ := smoothstep(12.0, 15.0, t)
			var zieh := sin(t * 5.0) * 0.28 * (1.0 - smoothstep(10.0, 11.0, t))
			for k in 2:
				var a: Dictionary = f.a if k == 0 else f.b
				a.arm_l.rotation.x = 1.5 * (1.0 - weg_)
				a.arm_r.rotation.x = 1.5 * (1.0 - weg_)
				a.n.position.x = (-1.0 if k == 0 else 1.0) + zieh
				a.k.rotation.x = (-1.0 if k == 0 else 1.0) * zieh * -0.6
				a.kopf.rotation.x = 0.4 * weg_
			if t < 11.0:
				f.banane.position = Vector3(zieh, 0.95, 0)
			var sx := lerpf(3.2, -4.5, clampf((t - 4.0) / 20.0, 0.0, 1.0))
			f.schnecke.position = Vector3(sx, 0, -0.75)
			f.schnecke.rotation.y = PI / 2
			if _einmal("a", 1.0): sagt(f.a, 1.6, "Meine Banane!"); main.play_sfx("schnatter", o, 2.0)
			if _einmal("b", 3.2): sagt(f.b, 1.6, "Nein, meine!"); main.play_sfx("schnatter", o, 2.0, 1.2)
			if _einmal("c", 5.4): sagt(f.a, 1.6, "Ich habe sie zuerst gesehen!"); main.play_sfx("schnatter", o, 2.0)
			if _einmal("d", 7.8): sagt(f.b, 1.6, "Und ich habe sie zuerst gerochen!"); main.play_sfx("schnatter", o, 2.0, 1.2)
			if _einmal("e", 11.0):
				main.play_sfx("plumps", o, -2.0, 1.3)
				bogen(f.banane, f.banane.global_position, node.to_global(Vector3(lerpf(3.2, -4.5, 7.7 / 20.0), 0.55, -0.75)), 0.8, 0.7, func(): f.huckepack = true)
			if f.has("huckepack"):
				f.banane.position = f.schnecke.position + Vector3(0, 0.6, 0)
			if _einmal("g", 16.0): sagt({"n": f.schnecke}, 1.0, "Danke!", 2.4)
			if _einmal("h", 19.0): sagt(f.a, 1.6, "Hinterher!")
			if _einmal("i", 21.0): sagt(f.b, 1.6, "Die holen wir nie ein.", 3.4)
		1:
			var u := clampf((t - 0.9) / 0.75, 0.0, 1.0)
			f.ast.position.y = lerpf(6.5, 0.1, u * u)
			f.ast.rotation.z = (1.0 - u) * 1.2
			if _einmal("a", 0.1): main.play_sfx("hk_aechz_1" if main.sfx.has("hk_aechz_1") else "creak", o + Vector3(0, 6, 0), 2.0)
			if _einmal("b", 0.85): main.play_sfx("knack", o + Vector3(0, 6, 0), 6.0)
			if _einmal("c", 1.65):
				main.play_sfx("fall", o, -6.0, 1.4)
				main.chips(o + Vector3(0, 0.3, 0), Color(0.42, 0.28, 0.16), 20)
				main.chips(o + Vector3(0, 0.6, 0), Color(0.4, 0.65, 0.25), 20)
			if _einmal("d", 4.2):
				f.eule.n.visible = true
				bogen(f.eule.n, o + Vector3(0, 6.5, 0), node.to_global(Vector3(0.1, 0.35, 0)), 0.4, 1.0)
			if _einmal("e", 5.6): sagt(f.eule, 1.0, "Huhu. Das war ich nicht."); main.play_sfx("huhu", o, 2.0)
			if _einmal("f", 9.0): sagt(f.eule, 1.0, "Der Ast war schon immer so.", 3.0)
			f.eule.n.rotation.y = sin(t * 0.9) * 0.9
		2:
			var d: float = main.local_player.global_position.distance_to(o)
			var a: Dictionary = f.a
			if d < 7.0:
				if f.ertappt <= 0.0:
					sagt(a, 1.6, ["Ich? Ich habe nichts gemacht. Ich stehe hier nur.", "Welche Trompete?", "Das war ein Vogel. Ein sehr schlechter."][int(t) % 3], 3.6)
					main.play_sfx("schnatter", o, 0.0, 1.3)
				f.ertappt = 3.0
			else:
				f.ertappt = maxf(0.0, f.ertappt - delta)
			var zu: bool = f.ertappt > 0.0
			var zp: Vector3 = node.to_local(main.local_player.global_position)
			a.n.rotation.y = lerp_angle(a.n.rotation.y, atan2(-zp.x, -zp.z) if zu else PI, minf(1.0, delta * 7.0))
			a.arm_r.rotation.x = lerpf(a.arm_r.rotation.x, -0.9 if zu else 1.75, minf(1.0, delta * 9.0))  # schnell hinter den Rücken
			a.arm_l.rotation.x = 0.0 if zu else 1.6
			a.kopf.rotation = Vector3(-0.3, sin(t * 2.0) * 0.4, 0) if zu else Vector3(-0.15, 0, 0)
			f.naechste -= delta
			if zu:
				f.naechste = maxf(f.naechste, 1.0)
			elif f.naechste <= 0.0:
				f.naechste = randf_range(2.6, 4.2)
				main.play_sfx("ei_trompete", o + Vector3(0, 1.2, 0), 2.0, randf_range(0.92, 1.1))
			a.k.scale.y = 1.0 + (0.05 * sin(t * 18.0) if f.naechste > 1.6 and not zu else 0.0)
		3:
			f.s0.position.x = -1.6 + 3.2 * (minf(t, 13.0) * 0.045 + maxf(0.0, t - 18.0) * 0.0446)
			f.s1.position.x = -1.6 + 3.2 * t * 0.037
			for k in 2:
				var s: Node3D = f["s%d" % k]
				s.position.x = minf(s.position.x, 1.75)
				s.scale = Vector3(1.5, 1.5, 1.5 * (1.0 + 0.07 * sin(t * 3.0 + k)))
			for z in FROSCH:
				if _einmal(z[1], z[0]):
					sagt(f.frosch, 0.8, z[1], 4.2)
					main.play_sfx("quak", o, 2.0, 1.1)
			f.frosch.n.position.y = absf(sin(t * 4.0)) * 0.18 if fposmod(t, 6.7) < 1.6 else 0.0
		4:
			var v := 6.0 * smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(9.0, 10.5, t))
			f.f.n.rotation.y += v * delta
			f.f.n.position = Vector3(cos(f.f.n.rotation.y), 0, -sin(f.f.n.rotation.y)) * 0.45
			for k in 4:
				f.f.beine[k].rotation.x = sin(t * 18.0 + (PI if k in [1, 2] else 0.0)) * 0.7 if v > 0.5 else 0.0
			f.f.kopf.rotation.y = 0.9 if t < 10.0 else sin(t * 5.0) * 0.5
			f.f.sw.rotation.z = sin(t * 20.0) * 0.6
			f.f.k.rotation.z = smoothstep(10.8, 11.3, t) * 1.45
			if _einmal("a", 0.5): main.play_sfx("quiek", o, 3.0, 1.2)
			if _einmal("b", 4.0): sagt(f.f, 1.3, "Gleich! Gleich habe ich ihn!"); main.play_sfx("quiek", o, 2.0, 1.4)
			if _einmal("c", 11.3): sagt(f.f, 1.3, "Der ist einfach zu schnell.", 4.0); main.play_sfx("plumps", o, 0.0); main.play_sfx("grunz", o, 0.0, 0.8)


func selbsttest() -> Array:
	var f := []
	if blech(8000, [[200.0, 0.1, 180.0]], 1.2, 0.2).size() != 800:
		f.append("waldzufall Klang")
	zuletzt = []
	var kam := []
	for i in MERKT + 1:
		kam.append(naechste())
	if range(MERKT + 1).any(func(i): return kam.count(kam[i]) > 1):
		f.append("waldzufall wiederholt sich %s" % str(kam))
	zuletzt = []
	f.append_array(main.KLANGLISTE.selbsttest(main))
	f.append_array(main.EIGENKLANG.selbsttest(main))
	return f


func posen() -> void:
	var a: float = main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.55))
	var o: Vector3 = main._at_q(a, lerpf(main.ZR[1], main.ZR[2], 0.55))
	for i in anzahl():
		main.shot_posen.append(["zufall%d" % i, func():
			main.day_time = 0.45
			uhr = 999.0
			main.unlocked_zone = maxi(main.unlocked_zone, 6)
			main.local_player.global_position = o
			var z := stelle(o, 7.4, 8.5, 2.0)
			if z == Vector3.INF:
				z = o + Vector3(7.5, 0, 0)
			var von := o
			for w in 16:  # von dort knipsen, wo kein Baum im Bild steht
				var d := Vector3(cos(w * TAU / 16.0), 0, sin(w * TAU / 16.0)) * (7.6 if i == 2 else 3.6)
				if [0.45, 0.7, 1.0].all(func(u): return main._trees_near(z + d * u, 1.6).is_empty()):
					von = z + d
					break
			main._pose(von, z, -0.12)
			var zu: Vector3 = von - z
			szene_fx(i, z, atan2(-zu.x, -zu.z))
			await get_tree().create_timer([3.6, 6.4, 1.2, 8.0, 4.8][i] if i < DAUER.size() else float(MEHR.SZENEN[i - DAUER.size()][2])).timeout])
