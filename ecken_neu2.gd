extends RefCounted
## Update 198 (139), neue geheime Orte: Ballon-Igel, Froschchor, Nachmach-Affe, Wiese der Windräder, Schnecken-Rennbahn


## Mit der Pumpe die Ballons aufblasen, bis der Igel abhebt. Er hat das mit den Stacheln vergessen.
class BallonIgel extends "res://ecken_neu.gd":
	const PUMPE := Vector3(1.9, 0, -2.0)
	const ZIEL := 6
	const DAUER := 12.0
	const PLATZ := [Vector3(0.0, 1.45, 0.05), Vector3(-0.42, 1.3, 0.12), Vector3(0.42, 1.3, 0.12)]
	var igel: Node3D
	var ballons: Array = []
	var kolben: Node3D
	var luft := 0.0
	var n := 0
	var hn := 0                  # Zähler beim Host, n ist nur das Bild
	var flug := -1.0
	var druck := 0.0

	func _init() -> void:
		wach = true

	func stand() -> Array:
		return [hn]

	func setze(d: Array) -> void:
		hn = int(d[0])
		if flug < 0.0:
			n = hn

	func bauen() -> void:
		n = hn   # die anderen haben vielleicht schon gepumpt
		teil("Rand2")
		teil("IgelPodest", Vector3(0, 0, 0.8))
		rohr(1.0, 0.42, Vector3(0, 0, 0.8))
		var p := teil("Pumpe", PUMPE, 0.35)
		kolben = teil("PumpeKolben", Vector3(0, 1.0, 0), 0.0, p)
		kiste(Vector3(1.0, 1.4, 0.7), PUMPE + Vector3(0, 0.7, 0))
		igel = gelenk(Vector3(0, 0.42, 0.8))
		teil("Igel", Vector3.ZERO, 0.0, igel)
		ballons = []
		for i in 3:
			var g := gelenk(PLATZ[i], igel)
			teil("BallonSchnur", Vector3.ZERO, 0.0, g)
			var b := farbig(teil("Ballon", Vector3(0, 0.95, 0), 0.0, g), BUNT[i])
			ballons.append([g, b])

	func nah(delta: float) -> void:
		druck = move_toward(druck, 0.0, delta * 3.0)
		kolben.position.y = 1.0 - 0.42 * sin(druck * PI)
		luft = lerpf(luft, float(n) / ZIEL, minf(1.0, delta * 4.0))
		var h := 0.0
		if flug >= 0.0:
			var alt := flug
			flug += delta
			h = 5.2 * smoothstep(0.4, 4.0, flug) * (1.0 - smoothstep(7.4, 11.0, flug))
			for i in 2:
				if alt < 6.8 + i * 1.3 and flug >= 6.8 + i * 1.3:
					ballons[i + 1][1].visible = false
					ton("pop", ballons[i + 1][1].global_position, 4.0, 0.8)
					funken(hier(ballons[i + 1][1].global_position), BUNT[i + 1], 14)
			if flug > DAUER:
				flug = -1.0
				n = 0
				luft = 0.0
		for i in 3:
			ballons[i][1].scale = Vector3.ONE * (0.3 + 0.95 * luft)
			ballons[i][0].rotation = Vector3(0.1 * sin(uhr * 1.3 + i), 0, [0.0, 0.42, -0.42][i] * (0.35 + 0.65 * luft) + 0.08 * sin(uhr * 1.1 + i * 2.0))
			if flug < 0.0:
				ballons[i][1].visible = true
		igel.position = Vector3(0.7 * sin(uhr * 0.8) * minf(1.0, h), 0.42 + h + 0.05 * absf(sin(uhr * 4.0)) * float(n > 0 and flug < 0.0), 0.8 + 0.5 * cos(uhr * 0.7) * minf(1.0, h))
		igel.rotation.z = 0.12 * sin(uhr * 1.9) * minf(1.0, h)

	func bitte(s: int, _was: String, _i: int) -> void:
		if not darf(s, 7.0, 350) or Time.get_ticks_msec() < int(ms.get("zu", 0)):
			return
		hn += 1
		alle("pump", [hn])
		if hn >= ZIEL:
			ms["zu"] = Time.get_ticks_msec() + int(DAUER * 1000.0) + 500
			sp.fertig(z, s, 3.6)
			hn = 0

	func fx(_was: String, d: Array) -> void:
		n = int(d[0])
		druck = 1.0
		if hoert():
			ton("balg", welt(PUMPE), 0.0, 1.0 + n * 0.07)
		if n == 1 and hoert():
			sagen("Mehr Luft! Ich will fliegen!", Vector3(0, 3.6, 0.8), 3.0)
		if n >= ZIEL:
			flug = 0.0
			if hoert():
				sagen("Ich fliiiege! Hoffentlich piekst mich nichts.", Vector3(0, 4.2, 0.0), 5.0)
				ton("huiii", welt(Vector3(0, 3, 0)), 0.0, 1.3)
				spaeter(8.6, func(): sagen("Hoppla. Meine Stacheln.", Vector3(0, 4.0, 0.0), 3.5))
			else:
				flug = -1.0
				n = 0

	func target() -> Array:
		return ["p"] if flug < 0.0 and schaut(welt(PUMPE + Vector3(0, 1.1, 0)), 3.2, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Pumpen"

	func use(_t: Array) -> void:
		will("p")


## Auf den Hocker steigen und dirigieren: fünf Frösche quaken das Lied dieser Zone
class Froschchor extends "res://ecken_neu.gd":
	const WL := preload("res://waldlieder.gd")
	const PULT := Vector3(0, 0, -3.5)
	const PLATZ := [Vector3(-2.3, 0.05, 0.9), Vector3(-1.35, 0.05, 2.7), Vector3(0, 0.05, 1.2), Vector3(1.35, 0.05, 2.7), Vector3(2.3, 0.05, 0.9)]
	const GROSS := [1.25, 1.05, 0.95, 0.85, 0.72]
	var frosch: Array = []   # [Frosch, Backe]
	var stimmen := PackedFloat32Array()
	var toene: Array = []    # [Sekunde, Frosch, Tonhöhe, Dauer]
	var t := -1.0
	var i_ton := 0

	func bauen() -> void:
		teil("Rand3")
		teil("FroschTeich")
		teil("FroschPodest", PULT + Vector3(0, 0, -0.9))
		rohr(0.6, 0.32, PULT + Vector3(0, 0, -0.9))
		teil("FroschPult", PULT + Vector3(0, 0, 0.1), PI)
		frosch = []
		stimmen.resize(5)
		stimmen.fill(0.0)
		for i in 5:
			teil("FroschStein", PLATZ[i], i * 1.1)
			rohr(0.9, 0.35, PLATZ[i])
			var f := teil("Frosch", PLATZ[i] + Vector3(0, 0.3, 0))
			f.scale = Vector3.ONE * GROSS[i]
			frosch.append([f, teil("FroschBacke", Vector3(0, 0.62, -0.36), 0.0, f)])

	func dauer() -> float:
		var d := 0.0
		var a: PackedInt32Array = WL.noten(zone())
		for i in a.size() / 3:
			if a[i * 3] < WL.BS.META:
				d = maxf(d, (a[i * 3 + 1] + a[i * 3 + 2]) / 1000.0)
		return d

	func _laden() -> void:
		toene = []
		var a: PackedInt32Array = WL.noten(zone())
		for i in a.size() / 3:
			if a[i * 3] < WL.BS.META:
				var h := a[i * 3]
				toene.append([a[i * 3 + 1] / 1000.0, clampi((h - 58) / 5, 0, 4), h, a[i * 3 + 2] / 1000.0])
		toene.sort_custom(func(p, q): return p[0] < q[0])

	func nah(delta: float) -> void:
		if t >= 0.0:
			t += delta
			while i_ton < toene.size() and t >= float(toene[i_ton][0]):
				var e: Array = toene[i_ton]
				stimmen[e[1]] = 1.0
				var hoehe := pow(2.0, (int(e[2]) - 69) / 12.0)
				ton("quak", welt(PLATZ[e[1]]), -3.0, clampf(hoehe, 0.5, 2.2))
				ton("marimba", welt(PLATZ[e[1]]), -7.0, clampf(hoehe, 0.4, 2.6))
				i_ton += 1
			if i_ton >= toene.size() and t > float(toene[-1][0]) + float(toene[-1][3]) + 0.4:
				t = -1.0
				bravo(Vector3(0, 2.4, 1.2))
				sagen("Quak! Du hast den Takt im Bein.", Vector3(0, 3.0, 1.2), 4.0)
		var l := ich()
		for i in 5:
			stimmen[i] = maxf(0.0, stimmen[i] - delta * 3.2)
			var f: Node3D = frosch[i][0]
			var s := stimmen[i]
			f.position.y = PLATZ[i].y + 0.3 + 0.22 * sin(s * PI)
			f.scale = Vector3(1.0 + 0.1 * s, 1.0 - 0.08 * s + 0.02 * sin(uhr * 2.0 + i), 1.0 + 0.1 * s) * float(GROSS[i])
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-(l.x - f.position.x), -(l.z - f.position.z)) if l.length() < 12.0 else 0.0, minf(1.0, delta * 3.0))
			frosch[i][1].scale = Vector3.ONE * (0.75 + 1.5 * s)

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 9.0, 1000) and Time.get_ticks_msec() > int(ms.get("zu", 0)):
			ms["zu"] = Time.get_ticks_msec() + int(dauer() * 1000.0) + 1500
			alle("sing", [])
			sp.fertig(z, s, 5.0)

	func fx(_was: String, _d: Array) -> void:
		if hoert():
			_laden()
			t = 0.0
			i_ton = 0
			ton("holzblock", welt(PULT), 0.0, 1.3)

	func target() -> Array:
		return ["d"] if t < 0.0 and schaut(welt(PULT + Vector3(0, 1.2, 0)), 3.0, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Dirigieren"

	func use(_t: Array) -> void:
		will("d")


## Im Spiegel steht ein Affe. Er macht alles nach, was du machst.
class Nachmacher extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 1.0)
	const SPRUENGE := 3
	var affe: Node3D
	var glied := {}
	var l_alt := Vector3.ZERO
	var gang := 0.0
	var weite := 0.0
	var boden := 0.0
	var oben := false
	var hopser := 0
	var salto := -1.0
	var gegruesst := false

	func bauen() -> void:
		teil("Rand2")
		teil("SpiegelRahmen", WO)
		teil("SpiegelRaum", WO)
		sp.d.schild("SPIEGEL", node, WO + Vector3(0, 3.5, -0.21), 60, Color(0.4, 0.2, 0.05), PI)
		for q in [-1.0, 1.0]:
			kiste(Vector3(0.4, 4.0, 2.5), WO + Vector3(q * 1.78, 2.0, 1.0))
		kiste(Vector3(3.4, 3.6, 0.12), WO + Vector3(0, 1.8, -0.02))   # die Scheibe
		licht(WO + Vector3(0, 3.0, 0.6), Color(1.0, 0.93, 0.8), 5.0, 1.4)
		affe = gelenk(WO + Vector3(0, 0.09, 1.0))
		var r := teil("AffeRumpf", Vector3(0, 0.62, 0), 0.0, affe)
		glied = {"r": r, "k": teil("AffeKopf", Vector3(0, 0.78, 0), 0.0, r)}
		for q in [-1, 1]:
			glied["a%d" % q] = teil("AffeArm", Vector3(q * 0.3, 0.68, 0), 0.0, r)
			glied["b%d" % q] = teil("AffeBein", Vector3(q * 0.16, 0.66, 0), 0.0, affe)
		gegruesst = false
		hopser = 0

	func nah(delta: float) -> void:
		var l := ich()
		var da := l.length() < 9.0 and l.z < WO.z
		var hoch := 0.0
		var hock := 0.0
		var schwung_ := 0.0
		if da:
			var lp = main.local_player
			weite = lerpf(weite, clampf(Vector2(l.x - l_alt.x, l.z - l_alt.z).length() / maxf(delta, 0.001) / 5.0, 0.0, 1.0), minf(1.0, delta * 8.0))
			boden = minf(l.y, boden + delta * 0.4)
			hoch = clampf(l.y - boden, 0.0, 1.3)
			hock = 1.0 if lp.schleicht else 0.0
			schwung_ = 1.0 if lp.chopping else 0.0
			if hoch > 0.35 and not oben:
				oben = true
				hopser += 1
				if hopser == 1:
					sagen("Uh! Das kann ich auch!", WO + Vector3(0, 5.3, 0), 2.5)
				if hopser >= SPRUENGE and salto < 0.0:
					hopser = 0
					will("salto")
			elif hoch < 0.1:
				oben = false
			affe.position.x = lerpf(affe.position.x, clampf(l.x, -1.15, 1.15), minf(1.0, delta * 10.0))
			affe.position.z = lerpf(affe.position.z, WO.z + clampf(0.55 - (l.z - WO.z + 1.0) * 0.15, 0.55, 1.6), minf(1.0, delta * 8.0))
			affe.rotation.y = lerp_angle(affe.rotation.y, atan2(-(l.x - affe.position.x), -(l.z - affe.position.z)), minf(1.0, delta * 10.0))
			if not gegruesst and l.length() < 5.5:
				gegruesst = true
				sagen("Bist du ich?", WO + Vector3(0, 5.3, 0), 3.0)
				ton("schnatter", welt(WO), -6.0)
		else:
			weite = lerpf(weite, 0.0, minf(1.0, delta * 4.0))
			boden = l.y
		l_alt = l
		gang += delta * 11.0 * weite
		var kopf_rot := 0.0
		if salto >= 0.0:
			salto += delta
			var k := clampf(salto / 0.9, 0.0, 1.0)
			hoch = 1.1 * 4.0 * k * (1.0 - k)
			kopf_rot = -TAU * k
			if salto > 3.0:
				salto = -1.0
		affe.position.y = 0.09 + hoch * 0.8 - hock * 0.22
		affe.rotation.x = kopf_rot
		glied.r.rotation.x = -0.35 * hock
		glied.k.rotation.z = 0.12 * sin(uhr * 1.6)
		var jubel := 1.0 if hoch > 0.2 or salto >= 0.0 else 0.0
		for q in [-1, 1]:
			var s := sin(gang + (0.0 if q > 0 else PI))
			glied["b%d" % q].rotation.x = s * 0.7 * weite + 0.7 * hock
			var a: Node3D = glied["a%d" % q]
			a.rotation.x = lerpf(a.rotation.x, -s * 0.7 * weite + (1.5 + 0.9 * sin(uhr * 14.0)) * schwung_, minf(1.0, delta * 14.0))
			a.rotation.z = lerpf(a.rotation.z, q * (0.25 + 2.3 * jubel), minf(1.0, delta * 14.0))

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "salto" and darf(s, 10.0, 2500):
			alle("salto")
			sp.fertig(z, s, 2.6)

	func fx(_was: String, _d: Array) -> void:
		salto = 0.0
		if hoert():
			ton("kicher", welt(WO), 0.0)
			sagen("Und jetzt du! Das kannst du nicht!", WO + Vector3(0, 5.3, 0), 4.0)
			spaeter(0.9, func(): bravo(WO + Vector3(0, 2.0, -0.4)))


## Neun Windräder drehen sich, wenn jemand vorbeirennt. Drehen alle zugleich, kommt der Blütenwirbel.
class Windraeder extends "res://ecken_neu.gd":
	const ORT := [Vector3(-2.6, 0, -2.6), Vector3(2.8, 0, -2.2), Vector3(-4.6, 0, 0.6), Vector3(4.6, 0, 0.9), Vector3(0, 0, 0.0), Vector3(-2.5, 0, 2.6), Vector3(2.4, 0, 2.9), Vector3(-0.8, 0, 5.0), Vector3(-4.3, 0, 3.4)]
	const HOCH := [1.7, 2.1, 2.6, 2.3, 3.4, 2.8, 2.2, 3.8, 3.2]
	const MIN := 1.6             # so schnell zählt als "dreht sich"
	const STURM := 9.0
	var rad: Array = []
	var v := PackedFloat32Array()
	var alt := {}
	var sturm := -1.0
	var gezeigt := 0
	var bluete: CPUParticles3D

	func bauen() -> void:
		teil("Rand1")
		rad = []
		v.resize(ORT.size())
		v.fill(0.0)
		for i in ORT.size():
			for k in ceili(HOCH[i]):
				var s := teil("WindStab", ORT[i] + Vector3(0, minf(k, HOCH[i] - 1.0), 0))
				s.scale = Vector3(1.0 + 0.004 * k, 1, 1.0 + 0.004 * k)
			rohr(0.09, HOCH[i], ORT[i])
			var r := teil("WindRad%d" % (i % 4 + 1), ORT[i] + Vector3(0, HOCH[i], -0.18))
			r.scale = Vector3.ONE * (0.75 + 0.13 * HOCH[i])
			rad.append(r)
		sp.d.schild("DREH UNS ALLE", node, Vector3(0, 0.9, -0.14), 46, Color(0.9, 0.25, 0.2), PI)
		bluete = staub(Vector3(0, 0.4, 0), Color(0.98, 0.6, 0.75), 90, 3.2, Vector3(0, 5.0, 0), 5.0, 0.13, 0.6)
		bluete.tangential_accel_min = 3.0
		bluete.tangential_accel_max = 6.0
		bluete.emitting = false

	func nah(delta: float) -> void:
		if sturm >= 0.0:
			sturm += delta
			for i in v.size():
				v[i] = maxf(v[i], 13.0 * (1.0 - sturm / STURM))
			if sturm > STURM:
				sturm = -1.0
		an(bluete, sturm >= 0.0 and sturm < STURM - 2.5)
		for p in main.players_node.get_children():
			var l := hier(p.global_position)
			if l.length_squared() > 90.0:
				continue
			var letzt: Vector3 = alt.get(p.name, l)
			alt[p.name] = l
			var tempo := minf(12.0, l.distance_to(letzt) / maxf(delta, 0.001))
			if tempo > 2.0:
				for i in v.size():
					if Vector2(l.x - ORT[i].x, l.z - ORT[i].z).length_squared() < 5.3:
						if v[i] < MIN:
							ton("wusch", welt(ORT[i] + Vector3(0, HOCH[i], 0)), -10.0, 1.2 + i * 0.06)
							note([0, 2, 4, 7, 9, 12, 14, 16, 19][i], ORT[i] + Vector3(0, HOCH[i], 0), -6.0)
						v[i] = maxf(v[i], tempo * 1.4)
		var zahl := 0
		for i in v.size():
			v[i] = move_toward(v[i], 0.25, delta * 0.42)
			rad[i].rotation.z += v[i] * delta
			zahl += int(v[i] >= MIN)
		if zahl == v.size() and sturm < 0.0 and ich().length() < 9.0 and gezeigt != 1:
			gezeigt = 1
			will("alle")
		elif zahl < v.size():
			gezeigt = 0

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "alle" and darf(s, 10.0, 9000):
			alle("sturm")
			sp.fertig(z, s, 4.0)

	func fx(_was: String, _d: Array) -> void:
		sturm = 0.0
		if hoert():
			ton("z_wind", welt(Vector3(0, 2, 0)), 4.0)
			ton("sz_stern", welt(Vector3(0, 4, 0)), -4.0, 1.4)
			bravo(Vector3(0, 3.6, 0))


## Das langsamste Rennen im ganzen Wald. Anfeuern hilft. Ein bisschen.
class Schnecken extends "res://ecken_neu.gd":
	const BAHN := Vector3(0, 0, 0.6)
	const ZEIT := 17.0
	const A := 3.9               # Start bei +A, Ziel bei -A (rechts und links von vorne)
	const NAMEN := ["Rosi", "Blitz", "Turbo"]
	var tier: Array = []
	var kopf := PackedFloat32Array([0, 0, 0])
	var schub := [0, 0, 0]
	var saat := 0
	var t := -1.0
	var erster := -1
	var schild_: Label3D

	func bauen() -> void:
		teil("Rand1")
		teil("SchneckenBahn", BAHN, PI)
		kiste(Vector3(9.4, 0.12, 3.9), BAHN + Vector3(0, 0.06, 0))
		for q in [-1.0, 1.0]:
			rohr(0.12, 2.7, BAHN + Vector3(-3.9, 0, q * 2.15))
		sp.d.schild("ZIEL", node, BAHN + Vector3(-3.83, 3.0, 0), 70, Color(0.95, 0.9, 0.8), PI * 0.5)
		tier = []
		for i in 3:
			var s := teil("Schnecke", _platz(i, 0.0), PI * 0.5)
			teil("SchneckenHaus%d" % (i + 1), Vector3.ZERO, 0.0, s)
			tier.append(s)
			sp.d.schild(NAMEN[i], node, BAHN + Vector3(4.3, 0.16, -1.3 + 1.3 * i), 30, Color(0.3, 0.18, 0.1), PI).rotation.x = -PI * 0.5

	func _platz(i: int, k: float) -> Vector3:
		return BAHN + Vector3(lerpf(A - 0.6, -A - 0.4, k), 0.12, -1.3 + 1.3 * i)

	## Weg von Schnecke i nach t Sekunden, 1 = im Ziel. Alle rechnen dasselbe aus.
	func lauf_(i: int, zeit: float) -> float:
		var f := 0.86 + 0.045 * float((saat >> (i * 3)) % 4)
		return zeit / ZEIT * f + 0.012 * sin(zeit * 1.1 + saat % 7 + i * 2.0) * minf(1.0, zeit) + 0.022 * mini(int(schub[i]), 9)

	func nah(delta: float) -> void:
		if t >= 0.0:
			t += delta
		for i in 3:
			var s: Node3D = tier[i]
			var weg := clampf(lauf_(i, t), 0.0, 1.0) if t >= 0.0 and t < ZEIT + 6.0 else 0.0
			var kriecht := t >= 0.0 and weg < 1.0
			s.position = s.position.lerp(_platz(i, weg), minf(1.0, delta * (6.0 if t >= 0.0 else 1.2)))
			var w := sin(uhr * (6.0 if kriecht else 1.6) + i * 2.0)
			s.scale = Vector3(1.0 + 0.03 * w, 1.0 + 0.04 * w, 1.0 - (0.09 if kriecht else 0.02) * w)
			if weg >= 1.0 and erster < 0:
				erster = i
				ton("trillerpfeife", welt(BAHN), -6.0)
				sagen(tr("%s gewinnt!") % NAMEN[i], BAHN + Vector3(-3.0, 3.9, 0), 5.0)
				bravo(_platz(i, 1.0) + Vector3(0, 1.2, 0))
				will("ziel", i)
			if erster == i and t < ZEIT + 6.0:
				s.position.y += 0.35 * absf(sin(uhr * 5.0))
		if t > ZEIT + 8.0:
			t = -1.0

	func bitte(s: int, was: String, i: int) -> void:
		if was == "los" and darf(s, 10.0, 500) and Time.get_ticks_msec() > int(ms.get("zu", 0)):
			ms["ab"] = Time.get_ticks_msec()
			ms["zu"] = Time.get_ticks_msec() + int((ZEIT + 8.5) * 1000.0)
			schub = [0, 0, 0]
			alle("los", [randi() % 4096])
		elif was == "hopp" and i >= 0 and i < 3 and darf(s, 10.0, 600) and Time.get_ticks_msec() < int(ms.get("zu", 0)) - 9000:
			schub[i] = mini(9, int(schub[i]) + 1)
			alle("hopp", [i, schub[i]])
		elif was == "ziel" and bei(s, mitte(), 30.0) and Time.get_ticks_msec() - int(ms.get("ab", Time.get_ticks_msec())) > 9000:
			sp.fertig(z, s, 3.0)

	func fx(was: String, d: Array) -> void:
		if was == "los":
			saat = int(d[0])
			schub = [0, 0, 0]
			t = 0.0
			erster = -1
			if hoert():
				ton("trillerpfeife", welt(BAHN), -4.0, 1.2)
				sagen("Auf die Plätze, fertig, gemütlich!", BAHN + Vector3(2.6, 3.2, 0), 4.0)
		else:
			schub[int(d[0])] = int(d[1])
			if hoert():
				funken(tier[int(d[0])].position + Vector3(0, 1.4, 0), BUNT[int(d[0]) + 1], 6)
				ton("klatsch", tier[int(d[0])].global_position, -4.0, 1.2)

	func target() -> Array:
		if t < 0.0:
			return ["los"] if schaut(welt(BAHN + Vector3(0, 0.5, 0)), 7.0, 0.6) else []
		if erster < 0:
			for i in 3:
				if schaut(tier[i].global_position + Vector3(0, 0.7, 0), 4.6, 0.93):
					return ["hopp", i]
		return []

	func prompt(tt: Array) -> String:
		return "[E] Rennen starten" if tt[0] == "los" else "[E] Anfeuern"

	func use(tt: Array) -> void:
		will(tt[0], tt[1] if tt.size() > 1 else 0)
