extends RefCounted
## Update 160, Orte mit Bäumen: Baum mit Tür, Baum mit Gesicht, hohler Riese, goldener Baum, Papageien-Baum. Modelle: art/ecken.py


## Dreimal klopfen, dann macht jemand auf. Drinnen wohnt ein Igel.
class Tuer extends "res://ecke.gd":
	const DRAUSSEN := ["Besetzt!", "Immer noch besetzt!", "Na gut. Aber Schuhe abtreten!"]
	const DRINNEN := ["Tee? Er ist aus Eicheln.", "Die Axt bleibt bitte draußen. Der Baum ist kitzlig.", "Ich habe auch ein Bett. Es ist leider mein Bett.", "Nebenan wohnt eine Eule. Sie singt unter der Dusche."]
	const IGEL := Vector3(0.1, 0.08, 0.3)
	var klopf := 0
	var satz := 0
	var tuer: Node3D
	var igel: Node3D
	var offen := 0.0

	func bauen() -> void:
		fest("TuerBaum")
		tuer = gelenk(Vector3(-0.52, 0, -2.95))
		teil("TuerBlatt", Vector3.ZERO, 0.0, tuer)
		kiste(Vector3(1.05, 2.3, 0.14), Vector3(0.52, 1.15, 0), tuer)
		igel = teil("Igel", IGEL)
		rohr(0.35, 1.0, IGEL)
		licht(Vector3(0, 2.6, 0), Color(1.0, 0.75, 0.45), 5.0, 1.6, true)
		licht(Vector3(0, 2.2, -3.8), Color(1.0, 0.75, 0.4), 5.0, 1.4)
		offen = 1.0 if x() > 0 else 0.0

	func nah(delta: float) -> void:
		offen = move_toward(offen, 1.0 if x() > 0 else 0.0, delta * 0.9)
		tuer.rotation.y = 1.95 * smoothstep(0.0, 1.0, offen)
		var l := ich()
		igel.position.y = IGEL.y + 0.03 * absf(sin(uhr * 2.2))
		if l.length() < 9.0:
			igel.rotation.y = lerp_angle(igel.rotation.y, atan2(-(l.x - IGEL.x), -(l.z - IGEL.z)), minf(1.0, delta * 4.0))

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "klopf" and x() == 0 and bei(s, welt(Vector3(0, 1, -3.6)), 5.0):
			klopf += 1
			alle("klopf", [klopf])
			if klopf >= 3:
				merke(1)
		elif was == "igel" and x() > 0 and bei(s, welt(IGEL), 4.0):
			satz += 1
			alle("igel", [satz])
			sp.fertig(z, s)

	func fx(was: String, d: Array) -> void:
		if was == "klopf":
			ton("klopf", welt(Vector3(0, 1.4, -3.0)), 2.0, 0.9)
			spaeter(0.6, func():
				sagen(DRAUSSEN[clampi(int(d[0]) - 1, 0, 2)], Vector3(0, 3.0, -3.8))
				ton("kicher", welt(Vector3(0, 1.4, -3.0)), -6.0, 1.7)
				if int(d[0]) >= 3:
					ton("tuer", welt(Vector3(0, 1.4, -3.0)), -6.0, 1.3))
		elif was == "igel":
			sagen(DRINNEN[(int(d[0]) - 1) % DRINNEN.size()], IGEL + Vector3(0, 1.6, 0))
			ton("kicher", welt(IGEL), -8.0, 1.9)

	func target() -> Array:
		if x() == 0:
			return ["klopf"] if schaut(welt(Vector3(0, 1.2, -3.0)), 3.4, 0.75) else []
		return ["igel"] if schaut(welt(IGEL + Vector3(0, 0.6, 0)), 2.8, 0.75) else []

	func prompt(t: Array) -> String:
		return "[E] An die kleine Tür klopfen" if t[0] == "klopf" else "[E] Mit dem Igel reden"

	func use(t: Array) -> void:
		will(t[0])


## Der Baum mit dem Gesicht lässt sich an der Nase kitzeln. Das findet er immer weniger lustig, bis er niesen muss.
class Gesicht extends "res://ecke.gd":
	const WORTE := ["He! Das ist meine Nase.", "Lass das. Ich bin ein ernster Baum.", "Hihi ... ich meine: Hör auf!", "Ich warne dich. Ich muss gleich ...", "HA ... HA ... HATSCHI!"]
	const NASE := Vector3(0, 2.6, -2.1)
	var n_ := 0
	var wut := 0.0
	var zorn := 0.0
	var niest := -1.0
	var augen: Array = []
	var brauen: Array = []
	var lider: Array = []
	var maul := {}

	func bauen() -> void:
		teil("GesichtBaum")
		rohr(1.75, 7.0, Vector3.ZERO)
		augen = []
		brauen = []
		lider = []
		for s in [-1.0, 1.0]:
			augen.append(teil("GAuge", Vector3(0.68 * s, 3.25, -1.8)))
			lider.append(teil("GLid", Vector3(0.68 * s, 3.25, -1.8)))
			brauen.append(teil("GBraue", Vector3(0.68 * s, 3.75, -1.98)))
			for t in [augen[-1], lider[-1], brauen[-1]]:
				t.scale = Vector3.ONE * 1.3
		for m in ["GMundZu", "GMundBoese", "GMundAuf"]:
			maul[m] = teil(m, Vector3(0, 1.85, -1.62))

	func nah(delta: float) -> void:
		zorn = move_toward(zorn, 0.0, delta * 0.12)
		wut = lerpf(wut, zorn, minf(1.0, delta * 5.0))
		if niest >= 0.0:
			niest += delta
			if niest > 2.2:
				niest = -1.0
		var zu: bool = fmod(uhr + z, 4.3) < 0.13 or (niest >= 0.0 and niest < 1.4)
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var l: Vector3 = ich() + Vector3(0, 1.5, 0) - augen[i].position
			if l.z < 0.0 and l.length() < 25.0:
				augen[i].rotation.y = lerp_angle(augen[i].rotation.y, clampf(atan2(-l.x, -l.z), -0.7, 0.7), minf(1.0, delta * 5.0))
				augen[i].rotation.x = clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.5, 0.3)
			lider[i].rotation.x = lerpf(lider[i].rotation.x, -1.35 if zu else 0.75 - 0.95 * wut, minf(1.0, delta * 18.0))
			brauen[i].rotation.z = s * lerpf(-0.12, 0.5, wut) + 0.04 * sin(uhr * 1.3)
			brauen[i].position.y = 3.86 - 0.26 * wut
		maul.GMundAuf.visible = niest >= 0.0 or fmod(_b_t, 0.34) > 0.17
		maul.GMundBoese.visible = not maul.GMundAuf.visible and wut > 0.4
		maul.GMundZu.visible = not maul.GMundAuf.visible and wut <= 0.4

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "kitzel" and niest < 0.0 and bei(s, welt(Vector3(0, 1, -2.6)), 5.0):
			n_ = n_ % 5 + 1
			alle("kitzel", [n_])
			if n_ == 5:
				sp.fertig(z, s)

	func fx(_was: String, d: Array) -> void:
		var n := clampi(int(d[0]), 1, 5)
		zorn = minf(1.0, n * 0.27)
		sagen(WORTE[n - 1], Vector3(0, 4.9, -2.4), 2.6)
		ton("creak", welt(NASE), -2.0, 1.5 - 0.15 * n)
		if n < 5:
			return
		niest = 0.0
		spaeter(1.4, func():
			ton("zisch", welt(NASE), 4.0, 0.6)
			ton("boing", welt(NASE), 0.0, 0.6)
			for i in 5:
				funken(Vector3(-1.6 + 0.8 * i, 2.0, -2.4), Color(0.4, 0.75, 0.3), 24)
				funken(P(i * 72.0, 2.5, 7.5), Color(0.45, 0.8, 0.3), 24)
			var l := ich()
			if l.z < 0.5 and l.length() < 7.0:  # der Nieser pustet dich weich weg
				main.local_player.push = xf().basis * Vector3(l.x * 0.8, 0, -13.0)
			main._shake_near(welt(NASE), 0.3, 14.0)
			zorn = 0.0
			spaeter(1.6, func(): sagen("Entschuldigung. War das deine Frisur?", Vector3(0, 4.9, -2.4))))

	func target() -> Array:
		return ["kitzel"] if niest < 0.0 and schaut(welt(Vector3(0, 2.0, -1.9)), 4.2, 0.72) else []

	func prompt(_t: Array) -> String:
		return "[E] An der Nase kitzeln"

	func use(_t: Array) -> void:
		will("kitzel")


## Umgefallener Riese, innen hohl: Man läuft hindurch, die Pilze gehen an und spielen ein Lied.
class Hohl extends "res://ecke.gd":
	const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0, 1.667, 1.5, 2.25]
	var pilze: Array = []   # [aus, an, Licht-Uhr]
	var gemeldet := false

	func bauen() -> void:
		fest("Hohl")
		pilze = []
		for i in 9:
			var p := Vector3(1.35 if i % 2 == 0 else -1.35, 0.28, -5.2 + i * 1.3)
			var an_ := teil("PilzAn", p, i * 1.7)
			an_.visible = false
			pilze.append([teil("PilzAus", p, i * 1.7), an_, 0.0])
		for zz in [-3.0, 3.0]:
			licht(Vector3(0, 1.8, zz), Color(0.45, 1.0, 0.85), 6.0, 0.9, true)
		staub(Vector3(0, 1.6, 0), Color(0.75, 1.0, 0.6), 14, 6.0, Vector3(0, 0.1, 0.1), 2.0, 0.06)

	func nah(delta: float) -> void:
		var l := ich()
		var drin: bool = absf(l.x) < 2.2 and absf(l.z) < 6.6 and l.y < 2.5
		var n := 0
		for i in pilze.size():
			var e: Array = pilze[i]
			if drin and absf(l.z - e[0].position.z) < 1.0:
				if e[2] <= 0.0:
					ton("spieluhr", welt(e[0].position), -4.0, 0.7 * TOENE[i])
				e[2] = 14.0
			e[2] = maxf(0.0, e[2] - delta)
			e[1].visible = e[2] > 0.0
			e[0].visible = not e[1].visible
			e[1].scale = Vector3.ONE * (1.0 + 0.35 * maxf(0.0, e[2] - 13.6) * 2.5)
			n += int(e[2] > 0.0)
		if n >= pilze.size() - 1 and not gemeldet:
			gemeldet = true
			will("lied")
		elif n == 0:
			gemeldet = false

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "lied" and bei(s, mitte(), 9.0):
			alle("lied")
			sp.fertig(z, s)

	func fx(_was: String, _d: Array) -> void:
		ton("sz_stern", welt(Vector3(0, 1.5, 0)), -4.0, 0.9)
		for i in 6:
			funken(Vector3(0, 1.2, -5.0 + i * 2.0), Color(0.5, 1.0, 0.8), 12)
		sagen("Der alte Riese summt mit.", Vector3(0, 2.6, 0))


## Sehr selten, einmal je Welt: Er klingelt, wenn jemand kommt. Schütteln spielt das ganze Lied.
class Gold extends "res://ecke.gd":
	const LIED := [1.0000, 1.3348, 1.0000, 1.4983, 1.0000, 1.6818, 2.0000, 1.7818, 1.6818, 1.4983, 1.3348, 1.1225]     # Anfang von "Hin und her", eine Quinte höher
	const WO := [[40.0, 2.5, 4.9], [28.0, 1.5, 4.3], [160.0, 2.3, 5.3], [270.0, 2.6, 4.7], [285.0, 1.7, 4.0]]
	var glocken: Array = []
	var klingt := 0.0
	var laub: CPUParticles3D

	func bauen() -> void:
		teil("GoldBaum")
		rohr(1.05, 6.0, Vector3.ZERO)
		glocken = []
		for w in WO:
			glocken.append(teil("Glocke", P(w[0], w[1], w[2])))
		laub = staub(Vector3(0, 6.6, 0), Color(1.0, 0.85, 0.3), 22, 6.0, Vector3(0.4, -1.0, 0.2), 2.6, 0.16, 0.02)
		licht(Vector3(0, 6.0, -2.0), Color(1.0, 0.85, 0.4), 13.0, 1.6, true)

	func nah(delta: float) -> void:
		klingt = move_toward(klingt, 0.12 if ich().length() < 22.0 else 0.0, delta * 0.35)
		for i in glocken.size():
			glocken[i].rotation.z = sin(uhr * (5.0 + i * 0.4) + i) * klingt * 0.8
			glocken[i].rotation.x = cos(uhr * (4.3 + i * 0.5) + i) * klingt * 0.5
		if klingt > 0.05 and fmod(uhr, 2.6) < delta:
			ton("spieluhr", welt(Vector3(0, 5, 0)), -10.0, LIED[int(uhr / 2.6) % LIED.size()])

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "schuettel" and klingt < 0.6 and bei(s, mitte(), 6.0):
			alle("schuettel")
			if not gefunden():
				main._give_alle({"juwel": 1})
				main._send_team(0, "%s hat den goldenen Baum geschüttelt. Jeder bekommt ein Juwel!" % main._pname(s))
			sp.fertig(z, s)

	func fx(_was: String, _d: Array) -> void:
		klingt = 1.0
		for i in LIED.size():
			spaeter(0.2 + i * 0.24, func():
				klingt = 1.0
				ton("spieluhr", welt(Vector3(0, 5, 0)), 0.0, LIED[i])
				funken(P(i * 97.0, 2.2, 5.5), Color(1.0, 0.82, 0.25), 12))

	func target() -> Array:
		return ["schuettel"] if klingt < 0.6 and schaut(welt(Vector3(0, 1.6, -0.9)), 3.6, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Den goldenen Baum schütteln"

	func use(_t: Array) -> void:
		will("schuettel")


## Papagei Plapper sagt alles nach, was gerade im Spiel gemeldet wurde.
class Papagei extends "res://ecke.gd":
	const AST := Vector3(-1.25, 2.93, -0.1)
	const EIGEN := ["Baum fällt! Kleiner Scherz.", "Wer hat hier Kekse?", "Opa schnarcht! Opa schnarcht!", "Schöne Axt! Schöne Axt!", "Ich war das nicht."]
	const DREH := ["Kra! %s", "%s Kra kra!", "Alle mal herhören! %s"]
	var n_ := 0
	var vogel: Node3D
	var fl: Array = []
	var flug := -1.0
	var auto_t := 6.0

	func bauen() -> void:
		teil("PapageiBaum")
		rohr(0.6, 5.0, Vector3.ZERO)
		vogel = gelenk(AST)
		modell("res://models/papagei.glb", "Papagei", Vector3.ZERO, 0.0, vogel)
		fl = [modell("res://models/papagei.glb", "PWingL", Vector3.ZERO, 0.0, vogel), modell("res://models/papagei.glb", "PWingR", Vector3.ZERO, 0.0, vogel)]
		vogel.scale = Vector3.ONE * 1.5
		sp.d.schild("SAG WAS!", node, Vector3(-1.9, 1.72, -0.15), 44, Color(0.26, 0.14, 0.06), PI)

	func nah(delta: float) -> void:
		var l := ich()
		if flug >= 0.0:
			flug += delta / 4.0
			var w := flug * TAU
			vogel.position = AST + Vector3(sin(w) * 4.0, sin(flug * PI) * 2.0, (cos(w) - 1.0) * 3.0)
			vogel.rotation.y = -w - PI * 0.5
			for i in 2:
				fl[i].rotation.z = (0.7 if i == 0 else -0.7) * sin(uhr * 22.0)
			if flug >= 1.0:
				flug = -1.0
				for f in fl:
					f.rotation.z = 0.0
			return
		vogel.position = AST + Vector3(0, 0.04 * absf(sin(uhr * (9.0 if _b_t > 0.0 else 1.5))), 0)
		if l.length() < 14.0:
			vogel.rotation.y = lerp_angle(vogel.rotation.y, atan2(-(l.x - AST.x), -(l.z - AST.z)), minf(1.0, delta * 3.0))
			auto_t -= delta
			if auto_t <= 0.0:
				auto_t = 11.0
				plappern(int(uhr), _gehoert())

	## das Letzte, was dieser Spieler gelesen hat
	func _gehoert() -> String:
		return str(main.messages.back()[0]) if not main.messages.is_empty() else ""

	func plappern(i: int, text: String) -> void:
		if text == "" or i % 3 == 2:
			text = EIGEN[i % EIGEN.size()]
		sagen(DREH[i % DREH.size()] % text.left(110), AST + Vector3(0, 1.0, 0), 4.0)
		ton("bird", welt(AST), 0.0, 0.7)
		ton("kicher", welt(AST), -8.0, 2.2)

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "sag" and bei(s, welt(Vector3(-1.2, 1, 0)), 6.0):
			n_ += 1
			alle("sag", [n_, _gehoert()])
			if n_ >= 3:
				sp.fertig(z, s)

	func fx(_was: String, d: Array) -> void:
		plappern(int(d[0]), str(d[1]))
		if int(d[0]) % 3 == 0 and node:
			flug = 0.0
			funken(AST, Color(0.9, 0.3, 0.2), 10)

	func target() -> Array:
		return ["sag"] if flug < 0.0 and schaut(welt(AST), 5.0, 0.72) else []

	func prompt(_t: Array) -> String:
		return "[E] Mit dem Papagei reden"

	func use(_t: Array) -> void:
		will("sag")
