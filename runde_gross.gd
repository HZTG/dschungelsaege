extends RefCounted
## Update 181: sechs große Dinge, die es erst ab Runde 2 gibt (runde_orte.gd verteilt, Modelle art/runden.py).
## Der Host rechnet auch, wenn er weit weg ist (wach). Einmal je Camp-Tag gibt es an jedem eine Kleinigkeit.


# ================================================================ Kaugummi-Gustav: ein Automat mit Hunger

class Kaugummi extends "res://runde_basis.gd":
	## Er will eine Farbe, du ziehst den richtigen Hebel. Die Kugel rollt außen herum in sein Maul. Nach drei richtigen macht er eine Blase
	const HEBEL := [Vector3(-1.5, 0.85, -3.7), Vector3(0, 0.85, -3.7), Vector3(1.5, 0.85, -3.7)]
	const MUND := Vector3(0, 1.9, -1.9)
	const ROLLT := 2.6
	const KNALL := 7.0            # so lange kaut und pustet er
	const ENDE := 10.0
	const DICK := 2.3
	const WUNSCH := ["Rot! Ich will eine rote Kugel! So rot wie ich!", "Gelb! Gelb schmeckt nach Quietscheente.", "Blau! Davon wird die Zunge so schön blau."]
	const NEIN := ["Bäh! Falsche Farbe!", "Pfui! Das schmeckt nach Socke!", "Igitt! Die behältst du!"]
	const JA := ["Mampf! Mehr!", "Mmmh! Eine passt noch rein!", "Achtung! Jetzt kommt die größte Blase der Welt!"]
	const KNOPF := ["[E] Rote Kugel", "[E] Gelbe Kugel", "[E] Blaue Kugel"]
	var wunsch := 0
	var satt := 0
	var roll := -1.0              # Kugel unterwegs seit
	var farbe := 0
	var blase := -1.0             # Blase seit
	var wer := 0
	var gut_von: Array = []       # Host: wer eine richtige Kugel geschickt hat
	var kiefer: Node3D
	var hebel: Array = []
	var kugeln: Array = []
	var ball: Node3D
	var haut: Node3D
	var kau := 0.0
	var frag := 1.0
	var geknallt := false

	## Weg der Kugel: hinten aus dem Korb, außen herum, am Ende ins Maul
	static func bahn(t: float) -> Vector3:
		if t > 0.9:
			return P(360.0, 2.35, 2.5).lerp(MUND, (t - 0.9) * 10.0)
		var f := pow(t / 0.9, 1.4)
		return P(180.0 + 180.0 * f, 2.35, 4.75 - 2.25 * f)

	func bauen() -> void:
		teil("GummiHaus")
		rohr(2.2, 0.45, Vector3.ZERO)
		rohr(1.75, 4.6, Vector3.ZERO)
		rohr(2.3, 4.6, Vector3(0, 4.6, 0))
		kiefer = teil("GummiKiefer", Vector3(0, 1.45, -1.7))
		hebel = []
		kugeln = []
		for i in 3:
			rohr(0.32, 1.2, Vector3(HEBEL[i].x, 0, HEBEL[i].z))
			hebel.append(teil("GummiHebel%d" % i, HEBEL[i]))
			var k := teil("GummiKugel%d" % i)
			k.visible = false
			kugeln.append(k)
		haut = teil("GummiBlase")
		haut.visible = false
		licht(Vector3(0, 6.4, -3.4), Color(1.0, 0.75, 0.6), 9.0, 2.2)

	func lauf(delta: float) -> void:
		var host: bool = multiplayer.is_server()
		if roll >= 0.0:
			roll += delta
			if roll >= ROLLT:
				roll = -1.0
				if host:
					_fressen()
		if blase >= 0.0:
			var alt := blase
			blase += delta
			if host and alt < KNALL and blase >= KNALL:
				sp.fertig(z, wer, 1.4)
				geschenk_alle(gut_von, "banane", 2, "Kaugummi-Gustav hat dir 2 Bananen geschenkt. Kaugummi verleiht er nur.")
			if blase >= ENDE:
				blase = -1.0
				satt = 0

	## Host: die Kugel ist im Maul
	func _fressen() -> void:
		var gut := farbe == wunsch
		var neu_satt := satt + int(gut)
		if gut and satt == 0:
			gut_von = []
		if gut and not wer in gut_von:
			gut_von.append(wer)
		var neu_wunsch := (wunsch + 1 + randi() % 2) % 3 if gut else wunsch
		alle("mampf", [gut, neu_wunsch, neu_satt])
		wunsch = neu_wunsch
		satt = neu_satt
		if satt >= 3 and blase < 0.0:
			blase = 0.0

	func nah(delta: float) -> void:
		for i in 3:
			hebel[i].rotation.x = lerpf(hebel[i].rotation.x, 0.0, minf(1.0, delta * 4.0))
			kugeln[i].visible = roll >= 0.0 and i == farbe
		if roll >= 0.0:
			var k: Node3D = kugeln[farbe]
			k.position = bahn(clampf(roll / ROLLT, 0.0, 1.0))
			k.rotation = Vector3(roll * 5.0, 0, roll * 7.0)
		kau = maxf(0.0, kau - delta)
		var auf := 0.02
		if roll > ROLLT * 0.6:
			auf = 0.5
		elif kau > 0.0 or blase >= 0.0 and blase < 2.0:
			auf = 0.16 + 0.16 * sin(uhr * 14.0)
		elif blase >= 2.0 and blase < KNALL:
			auf = 0.3
		kiefer.position.y = lerpf(kiefer.position.y, 1.95 - auf, minf(1.0, delta * 12.0))
		_blase()
		if roll < 0.0 and blase < 0.0 and kau <= 0.0:
			frag -= delta
			if frag <= 0.0 and ich().length() < 13.0:
				frag = 9.0
				sagen(WUNSCH[wunsch], Vector3(0, 5.0, -3.0), 5.0)

	func _blase() -> void:
		haut.visible = blase >= 2.0 and blase < KNALL
		if blase >= 0.0 and blase < KNALL:
			geknallt = false
		if haut.visible:
			var r := 0.15 + (DICK - 0.15) * pow((blase - 2.0) / (KNALL - 2.0), 0.8)
			var zitter := 0.05 * sin(uhr * 23.0) * clampf(blase - 5.0, 0.0, 1.0)
			haut.position = Vector3(0, 2.0 + r * 1.05, -2.0 - r * 0.6)
			haut.scale = Vector3(r * (1.0 + zitter), r * (1.0 - zitter), r * (1.0 + zitter))
		elif blase >= KNALL and not geknallt:
			geknallt = true
			var m := Vector3(0, 4.4, -3.4)
			ton("bumm", welt(m), 0.0, 1.5)
			ton("platsch", welt(m), 2.0, 0.8)
			for k in 5:
				funken(m + Vector3(k - 2, 0, 0), Color(0.96, 0.54, 0.72), 14)
			for p in main.players_node.get_children():  # alle, die danebenstehen, bekommen etwas ab
				if hier(p.global_position).length() < 11.0:
					main.chips(p.global_position + Vector3(0, 1.9, 0), Color(0.96, 0.54, 0.72), 16)
					ton("quiek", p.global_position)
			sagen("Hoppla. Jetzt klebt ihr alle.", Vector3(0, 5.0, -3.0), 3.0)

	func bitte(s: int, was: String, i: int) -> void:
		if was != "kugel" or i < 0 or i > 2 or roll >= 0.0 or blase >= 0.0 or not darf(s, 9.0, 400):
			return
		wer = s
		alle("kugel", [i])
		farbe = i
		roll = 0.0

	func fx(was: String, d: Array) -> void:
		if was == "kugel":
			farbe = clampi(int(d[0]), 0, 2)
			roll = 0.0
			if hoert():
				hebel[farbe].rotation.x = -0.7
				ton("klack", welt(HEBEL[farbe]))
				ton("ratter", welt(Vector3(-2.3, 3.6, 0)), -4.0)
			return
		roll = -1.0
		wunsch = int(d[1])
		satt = int(d[2])
		if satt >= 3:
			blase = 0.0
		if not hoert():
			return
		frag = 3.4
		if not d[0]:
			ton("grunz", welt(MUND))
			sagen(NEIN[randi() % NEIN.size()], Vector3(0, 5.0, -3.0), 2.4)
			_ausspucken()
			return
		kau = 1.4
		ton("biss", welt(MUND), 2.0, 0.7)
		sagen(JA[clampi(satt - 1, 0, 2)], Vector3(0, 5.0, -3.0), 2.6)

	func _ausspucken() -> void:
		var k := teil("GummiKugel%d" % farbe, MUND)
		var tw := k.create_tween()
		tw.tween_property(k, "position", Vector3(1.2, 3.4, -5.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(k, "position", Vector3(2.0, 0.36, -7.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): ton("boing", k.global_position))
		tw.tween_property(k, "position", Vector3(3.6, 0.36, -7.6), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.5)
		tw.tween_property(k, "scale", Vector3.ONE * 0.05, 0.25)
		tw.tween_callback(k.queue_free)

	func stand() -> Array:
		return [wunsch, satt, blase]

	func setze(d: Array) -> void:
		wunsch = int(d[0])
		satt = int(d[1])
		if absf(blase - float(d[2])) > 0.6:
			blase = float(d[2])

	func target() -> Array:
		if roll >= 0.0 or blase >= 0.0:
			return []
		var l := ich()
		var i := clampi(roundi((l.x + 1.5) / 1.5), 0, 2)
		return [i] if schaut(welt(HEBEL[i] + Vector3(0, 0.6, 0)), 3.0, 0.75) else []

	func prompt(t: Array) -> String:
		return KNOPF[t[0]]

	func use(t: Array) -> void:
		will("kugel", t[0])


# ================================================================ Riesenrad

class Rad extends "res://runde_basis.gd":
	const H := 6.5
	const RR := 4.7
	const KURBEL := Vector3(4.0, 1.3, -2.9)
	const VMAX := 0.6
	const LIED := [0, 7, 7, 4, 9, 9, 2, 7, 7, -1, 7, 7, 0, 7, 7, 5, 9, 9, 7, 5, 2, 0, 4, 7]
	var v := 0.0
	var w := 0.0
	var rad: Node3D
	var gondel: Array = []
	var kurbel: Node3D
	var ton_t := 0.0
	var ton_i := 0
	var such := 0.0

	static func platz(i: int, winkel: float) -> Vector3:
		var a := i * TAU / 6.0 + winkel
		return Vector3(sin(a) * RR, H + cos(a) * RR, 0)

	func bauen() -> void:
		teil("RadGestell")
		for sx in [-1.0, 1.0]:
			for zz in [-1.7, 1.7]:
				var von := Vector3(sx * 2.7, 0, zz)
				var bis := Vector3(sx * 0.18, H, zz * 0.9)
				kiste(Vector3(0.44, von.distance_to(bis), 0.44), von.lerp(bis, 0.5), null, Vector3(0, 0, sx * atan2(2.52, H)))
		kiste(Vector3(0.6, 1.5, 0.6), Vector3(4.0, 0.75, -2.6))
		rad = gelenk(Vector3(0, H, 0))
		teil("RadRad", Vector3.ZERO, 0.0, rad)
		kurbel = teil("RadKurbel", KURBEL)
		gondel = []
		for i in 6:
			var g := gelenk(platz(i, w))
			var mi := teil("RadGondel%d" % (i % 3), Vector3.ZERO, 0.0, g)
			var b := BoxShape3D.new()
			b.size = Vector3(1.3, 0.12, 1.3)
			form(b, Vector3(0, -1.74, 0), g)
			for k in 8:  # Rand, damit niemand herausläuft
				var a := k * TAU / 8.0
				kiste(Vector3(0.64, 1.0, 0.08), Vector3(sin(a) * 0.76, -1.2, cos(a) * 0.76), g, Vector3(0, a, 0))
			mi.visibility_range_end = 220.0
			gondel.append(g)
		licht(Vector3(0, H, -2.6), Color(1.0, 0.75, 0.45), 11.0, 2.4)

	func lauf(delta: float) -> void:
		v = maxf(0.0, v - delta * 0.014)
		w = fposmod(w + v * delta, TAU)
		if not multiplayer.is_server():
			return
		such -= delta
		if such > 0.0:
			return
		such = 0.5
		for p in main.players_node.get_children():
			var l := hier(p.global_position)
			if l.y > H + 1.6 and l.y < H + RR and absf(l.z) < 1.6 and absf(l.x) < 3.6:
				sp.fertig(z, p.peer_id, 0.6)
				geschenk(p.peer_id, "banane", 2, "Ganz oben hat ein Affe vergessen, seine 2 Bananen mitzunehmen.")

	func physik(_delta: float) -> void:
		if gondel.is_empty():
			return
		rad.rotation.z = -w
		for i in 6:
			var g: Node3D = gondel[i]
			var alt := g.global_transform
			g.position = platz(i, w)
			g.rotation.z = sin(uhr * 1.7 + i) * 0.03 * clampf(v * 3.0, 0.0, 1.0)
			if v > 0.0:
				mitnehmen(alt, g.global_transform, AABB(Vector3(-0.85, -1.9, -0.85), Vector3(1.7, 1.9, 1.7)))

	func nah(delta: float) -> void:
		kurbel.rotation.z -= v * delta * 5.0
		if v < 0.06:
			return
		ton_t -= delta
		if ton_t <= 0.0:
			ton_t = 0.3 / clampf(0.6 + v, 0.6, 1.2)
			note(LIED[ton_i], Vector3(0, H, 0), -8.0 if ton_i % 3 else -4.0)
			ton_i = (ton_i + 1) % LIED.size()

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "kurbel" and darf(s, 14.0, 250):
			v = minf(VMAX, v + 0.13)
			alle("kurbel", [v, w])

	func fx(_was: String, d: Array) -> void:
		v = float(d[0])
		w = float(d[1])
		if hoert():
			ton("creak", welt(KURBEL), -4.0, 0.8 + v)

	func stand() -> Array:
		return [v, w]

	func setze(d: Array) -> void:
		v = float(d[0])
		w = float(d[1]) if absf(angle_difference(w, float(d[1]))) > 0.12 else w

	## In welcher Gondel steht der eigene Spieler?
	func drin() -> int:
		var l := ich()
		for i in gondel.size():
			var p: Vector3 = gondel[i].position
			if absf(l.x - p.x) < 0.8 and absf(l.z) < 0.8 and l.y > p.y - 2.0 and l.y < p.y - 0.4:
				return i
		return -1

	func unten() -> int:
		for i in gondel.size():
			if gondel[i].position.y < H - RR * 0.86:
				return i
		return -1

	func target() -> Array:
		var g := drin()
		if g >= 0:
			return ["aus" if gondel[g].position.y < H - RR * 0.86 else "schwung"]
		if schaut(welt(KURBEL), 3.4, 0.8):
			return ["kurbel"]
		var u := unten()
		if u >= 0 and schaut(welt(gondel[u].position + Vector3(0, -1.0, 0)), 3.8, 0.8):
			return ["ein"]
		return []

	func prompt(t: Array) -> String:
		return {"aus": "[E] Aussteigen", "schwung": "[E] Schwung geben", "kurbel": "[E] Kurbeln", "ein": "[E] Einsteigen"}[t[0]]

	func use(t: Array) -> void:
		var lp = main.local_player
		match t[0]:
			"aus":
				lp.global_position = welt(Vector3(0, 0.4, -3.2))
			"ein":
				var u := unten()
				if u >= 0:
					lp.global_position = welt(gondel[u].position + Vector3(0, -1.6, 0))
					ton("klopf", lp.global_position)
					if v < 0.2:
						will("kurbel")
			_:
				will("kurbel")


# ================================================================ Baum-Rakete

class Rakete extends "res://runde_basis.gd":
	const OFEN := Vector3(3.1, 0.8, -2.6)
	const START := 3.6            # so lange zählt der Affe
	const WEG := 9.0
	const HEIM := 13.0
	const DA := 25.0
	const HOCH := 170.0
	const MITBRINGSEL := [["kokos", 3, "Die Rakete hat dir 3 Kokosnüsse vom Mond mitgebracht. Sie sehen aus wie Kokosnüsse von hier."], ["melone", 1, "Die Rakete hat dir 1 Melone mitgebracht. Der Mond ist also gar nicht aus Käse."],
		["banane", 3, "Die Rakete hat dir 3 Bananen mitgebracht. Oben war Affen-Tag."], ["kohle", 2, "Die Rakete hat dir 2 Kohle mitgebracht. Das war vorhin noch ihr Heck."]]
	var holz := 0
	var t := -1.0
	var wer := 0
	var ding: Node3D
	var flamme: Node3D
	var schirm: Node3D
	var rauch: CPUParticles3D
	var qualm: CPUParticles3D
	var gesagt := 0

	func bauen() -> void:
		teil("RaketeRampe")
		rohr(2.4, 0.42, Vector3.ZERO)
		rohr(0.75, 1.5, Vector3(3.1, 0, -1.9))
		kiste(Vector3(1.4, 8.4, 1.2), Vector3(-2.45, 4.2, 1.68))
		ding = gelenk(Vector3(0, 0.4, 0))
		var mi := teil("RaketeKoerper", Vector3.ZERO, 0.0, ding)
		mi.visibility_range_end = 500.0
		rohr(1.25, 8.4, Vector3.ZERO, ding)
		flamme = teil("RaketeFlamme", Vector3(0, 0.15, 0), 0.0, ding)
		schirm = teil("RaketeSchirm", Vector3(0, 8.6, 0), 0.0, ding)
		schirm.visible = false
		flamme.visible = false
		flamme.visibility_range_end = 500.0
		rauch = staub(Vector3(0, 0.3, 0), Color(0.93, 0.9, 0.86), 60 if not main.mobile else 26, 1.8, Vector3(0, -5.0, 0), 0.8, 0.55, -1.0, ding)
		rauch.spread = 40.0
		rauch.emitting = false
		rauch.visibility_range_end = 400.0
		qualm = staub(Vector3(3.1, 2.3, -1.9), Color(0.75, 0.72, 0.7), 14, 2.0, Vector3(0, 1.6, 0), 0.12, 0.22, -0.4)
		licht(Vector3(3.1, 0.8, -3.2), Color(1.0, 0.5, 0.2), 5.0, 1.6, true)

	## Höhe über der Rampe zur Zeit tt
	static func hoehe(tt: float) -> float:
		if tt < START:
			return 0.0
		if tt < WEG:
			return pow((tt - START) / (WEG - START), 2.2) * HOCH
		if tt < HEIM:
			return HOCH
		var f := clampf((tt - HEIM) / (DA - 2.0 - HEIM), 0.0, 1.0)
		return 52.0 * pow(1.0 - f, 1.25)

	func lauf(delta: float) -> void:
		if t < 0.0:
			return
		t += delta
		if t >= DA:
			t = -1.0
			holz = 0
			if multiplayer.is_server():
				var m: Array = MITBRINGSEL[main.draussen.klima.tage() % MITBRINGSEL.size()]
				sp.fertig(z, wer, 0.4)
				geschenk(wer, m[0], m[1], m[2])

	func nah(_delta: float) -> void:
		an(qualm, holz > 0 or t >= 0.0)
		var y := hoehe(t)
		var steigt := t >= START and t < WEG
		var sinkt := t >= HEIM and t < DA - 2.0
		ding.position = Vector3(0, 0.4 + y, 0)
		ding.visible = not (t >= WEG and t < HEIM)
		ding.rotation = Vector3.ZERO
		if t > 1.0 and t < START:
			ding.rotation.z = sin(uhr * 40.0) * 0.012 * (t - 1.0)
		elif sinkt:
			ding.rotation = Vector3(sin(uhr * 1.1) * 0.12, uhr * 0.25, cos(uhr * 1.3) * 0.12) * clampf(y / 6.0, 0.0, 1.0)
		flamme.visible = t > 1.4 and t < WEG
		flamme.scale = Vector3(1, 0.7 + 0.35 * absf(sin(uhr * 31.0)) + (0.6 if steigt else 0.0), 1)
		an(rauch, t > 1.4 and t < WEG)
		schirm.visible = t >= HEIM or t > DA - 2.5
		if t >= HEIM and y < 9.0:
			platz_da(Vector3.ZERO, 1.6, 1.6)
		_ansage()

	func _ansage() -> void:
		if t < 0.0:
			gesagt = 0
			return
		for e in [[1, 0.1, "Drei!"], [2, 1.1, "Zwei!"], [3, 2.1, "Eins! Und ein halb!"], [4, START, "HUIIII!"], [5, WEG + 1.0, "Gleich ist sie wieder da. Hoffentlich."], [6, HEIM + 1.0, "Da ist sie! Mit einem Fallschirm aus Blättern!"], [7, DA - 1.8, "Gelandet! Was hat sie wohl mitgebracht?"]]:
			if gesagt < e[0] and t >= e[1]:
				gesagt = e[0]
				if t < float(e[1]) + 1.0:
					sagen(e[2], Vector3(2.6, 3.4, -2.2), 1.0 if e[0] < 3 else 2.8)
					ton({3: "z_grollen", 4: "bumm", 6: "funkeln", 7: "plumps"}.get(e[0], "schnatter"), welt(Vector3(0, 2, 0)))
					if e[0] == 4:
						ton("wusch", welt(Vector3(0, 6, 0)), 4.0, 0.6)

	func bitte(s: int, was: String, _i: int) -> void:
		if was != "holz" or t >= 0.0 or not darf(s, 9.0, 450):
			return
		var n := holz + 1
		alle("holz", [n])
		holz = n
		wer = s
		if n >= 3:
			t = 0.0

	func fx(_was: String, d: Array) -> void:
		holz = int(d[0])
		if holz >= 3:
			t = 0.0
		if hoert():
			ton("dampf", welt(OFEN), 4.0)
			funken(OFEN, Color(1.0, 0.6, 0.2), 16)
			if holz < 3:
				sagen(["Mehr Holz! Der Mond ist weit weg.", "Noch ein Scheit! Es brodelt schon."][holz - 1], Vector3(2.6, 3.4, -2.2), 2.6)

	func stand() -> Array:
		return [holz, t]

	func setze(d: Array) -> void:
		holz = int(d[0])
		if absf(t - float(d[1])) > 0.6:
			t = float(d[1])

	func target() -> Array:
		return ["holz"] if t < 0.0 and schaut(welt(OFEN), 3.6, 0.8) else []

	func prompt(_t: Array) -> String:
		return "[E] Holz in den Ofen (%d von 3)" % holz

	func use(_t: Array) -> void:
		will("holz")


# ================================================================ Puppentheater

class Theater extends "res://runde_basis.gd":
	const PUPPEN := ["PuppeOpa", "PuppeAffe", "PuppeBaer", "PuppeBaum"]
	const ORTE := [Vector3(-2.4, 1.0, 1.7), Vector3(-0.8, 1.0, 1.5), Vector3(0.9, 1.0, 1.9), Vector3(2.6, 1.0, 1.7)]
	const ZEILE := 3.4
	## [wer spricht, Satz]
	const STUECKE := [
		[[0, "Dieser Baum muss weg! Ich brauche ihn für meinen Schaukelstuhl."], [3, "Nein danke. Ich brauche mich selber."], [1, "König Affe sagt: Der Baum gehört mir! Alles gehört mir!"], [2, "Auch mein Honig?"], [1, "Der besonders."], [2, "Dann sitze ich jetzt auf deiner Krone."], [3, "Und ich bleibe einfach stehen. Das kann ich am besten."]],
		[[2, "Ich habe geträumt, ich bin ein Schmetterling."], [0, "Und jetzt?"], [2, "Jetzt träumt ein Schmetterling, er ist ein Bär."], [1, "Ich träume immer nur von Bananen."], [3, "Ich träume vom Laufen. Einmal bis da drüben!"], [0, "Das sind zwei Meter."], [3, "Für einen Baum ist das eine Weltreise."]],
		[[1, "Hilfe! Jemand hat meine Banane gestohlen!"], [0, "Ich war es nicht. Ich habe gar keine Zähne für Bananen."], [2, "Ich war es auch nicht. Mampf. Mampf."], [3, "Ich habe alles gesehen. Ich stehe ja den ganzen Tag hier."], [1, "Und? Wer war es?"], [3, "Du. Du hast sie gestern gegessen."], [1, "Ach ja. Die war gut."]]]
	var stueck := -1
	var t := 0.0
	var wer := 0
	var puppen: Array = []
	var vorhang: Array = []
	var zeile := -1

	static func dauer() -> float:
		return 2.2 + 7 * ZEILE + 3.0

	func bauen() -> void:
		teil("TheaterBuehne")
		kiste(Vector3(8.4, 1.0, 3.8), Vector3(0, 0.5, 2.15))
		kiste(Vector3(8.4, 5.0, 0.3), Vector3(0, 3.4, 3.95))
		for sx in [-1.0, 1.0]:
			rohr(0.45, 6.0, Vector3(sx * 4.35, 0, 0.35))
			kiste(Vector3(0.3, 5.0, 3.4), Vector3(sx * 4.2, 3.4, 2.1))
		puppen = []
		for i in 4:
			puppen.append(teil(PUPPEN[i], ORTE[i]))
		main.draussen.schild("PUPPENTHEATER", node, Vector3(0, 5.55, -0.03), 96, Color(0.45, 0.12, 0.1), PI)
		vorhang = [teil("TheaterVorhangL", Vector3(-3.95, 5.1, 0.42)), teil("TheaterVorhangR", Vector3(3.95, 5.1, 0.42))]
		licht(Vector3(-2.6, 3.6, -1.6), Color(1.0, 0.8, 0.5), 7.0, 2.0)
		licht(Vector3(2.6, 3.6, -1.6), Color(1.0, 0.8, 0.5), 7.0, 2.0)

	func lauf(delta: float) -> void:
		if stueck < 0:
			return
		t += delta
		if t > dauer():
			stueck = -1
			zeile = -1
			if multiplayer.is_server():
				sp.fertig(z, wer, 0.4)
				geschenk(wer, "melone", 1, "Die Puppen haben dir 1 Melone geschenkt. Eigentlich war sie für den Bären.")

	func nah(delta: float) -> void:
		var spielt := stueck >= 0 and t < dauer() - 1.6
		var auf: float = lerpf(vorhang[0].scale.x, 0.16 if spielt else 1.0, minf(1.0, delta * 2.2))
		for q in vorhang:
			q.scale.x = auf
		var n := int((t - 2.2) / ZEILE) if spielt and t > 2.2 else -1
		for i in 4:
			var p: Node3D = puppen[i]
			var redet: bool = n >= 0 and n < 7 and int(STUECKE[stueck][n][0]) == i
			var o: Vector3 = ORTE[i]
			p.position = o + Vector3(0, 0.06 * sin(uhr * 1.7 + i) + (0.22 * absf(sin(uhr * 9.0)) if redet else 0.0), -0.5 if redet else 0.0)
			p.rotation.z = sin(uhr * 2.1 + i * 1.7) * 0.06 + (0.12 * sin(uhr * 11.0) if redet else 0.0)
			if n >= 7:  # Verbeugung
				p.rotation.x = -0.5 * absf(sin((t - 2.2 - 7 * ZEILE) * 2.0))
			else:
				p.rotation.x = 0.0
		if n != zeile:
			zeile = n
			if n >= 0 and n < 7:
				var e: Array = STUECKE[stueck][n]
				sagen(e[1], ORTE[e[0]] + Vector3(0, 2.6, -1.6), ZEILE - 0.2)
				ton("schnatter", welt(ORTE[e[0]] + Vector3(0, 1.5, 0)), -4.0, [0.7, 1.35, 0.5, 0.9][e[0]])
			elif n == 7:
				ton("fanfare", welt(Vector3(0, 3, 0)), -4.0)

	func bitte(s: int, was: String, _i: int) -> void:
		if not darf(s, 11.0):
			return
		if was == "vorhang" and stueck < 0:
			wer = s
			stueck = main.draussen.klima.tage() % STUECKE.size()
			t = 0.0
			alle("vorhang", [stueck])
		elif was == "klatschen" and stueck >= 0:
			alle("klatschen", [])

	func fx(was: String, d: Array) -> void:
		if was == "vorhang":
			stueck = int(d[0])
			t = 0.0
			zeile = -1
		if not hoert():
			return
		if was == "vorhang":
			ton("glocke", welt(Vector3(0, 4, 0)), -2.0)
			ton("wusch", welt(Vector3(0, 3, 0)), 0.0, 0.7)
		else:
			ton("applaus", welt(Vector3(0, 1, -3)))
			for k in 3:
				funken(Vector3(-2.5 + k * 2.5, 4.4, -0.4), [Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.5, 0.8, 1)][k], 8)

	func stand() -> Array:
		return [stueck, t]

	func setze(d: Array) -> void:
		stueck = int(d[0])
		if absf(t - float(d[1])) > 0.8:
			t = float(d[1])

	func target() -> Array:
		var l := ich()
		if l.z < 1.0 and l.z > -7.0 and absf(l.x) < 5.0 and schaut(welt(Vector3(clampf(l.x, -3.0, 3.0), 2.4, 0.2)), 8.0, 0.75):
			return ["klatschen" if stueck >= 0 else "vorhang"]
		return []

	func prompt(t_: Array) -> String:
		return "[E] Klatschen" if t_[0] == "klatschen" else "[E] Vorhang auf!"

	func use(t_: Array) -> void:
		if t_[0] == "klatschen":
			main.local_player.cheer()
		will(t_[0])


# ================================================================ Klangtreppe

class Klang extends "res://runde_basis.gd":
	const STUFEN := 32
	const AB := 22.5              # Winkel der ersten Stufe
	const LIED := [-5, 0, -5, 2, -5, 4, 7, 5, 4, 2, 0, -3, -5, 2, -5, 4, -5, 5, 7, 5, 4, 2, 0, 4, 9, 12, 11, 7, 9, 5, 2, 0]     # "Hin und her", das Lied des Spiels: genau 32 Töne
	const GLOCKE := Vector3(0, 11.9, 0.6)
	var stufen: Array = []
	var druck := PackedFloat32Array()
	var letzte := {}              # Spieler -> Stufe
	var glocke: Node3D
	var schwung := 0.0

	func _init() -> void:
		wach = false

	static func stufe_y(i: int) -> float:
		return 0.28 * (i + 1) - 0.09

	func bauen() -> void:
		fest_stamm()
		stufen = []
		druck.resize(STUFEN)
		druck.fill(0.0)
		for i in STUFEN:
			stufen.append(teil("KlangStufe%d" % (i % 8), Vector3(0, stufe_y(i), 0), -deg_to_rad(AB + 22.5 * i)))
		wendel(0.9, 3.0, 9.12, AB - 11.0, 720.0, 0.12)
		glocke = gelenk(GLOCKE)
		teil("KlangGlocke", Vector3.ZERO, 0.0, glocke)
		letzte = {}
		licht(Vector3(0, 10.8, -1.4), Color(1.0, 0.85, 0.5), 9.0, 1.8)

	func fest_stamm() -> void:
		teil("KlangStamm")
		rohr(0.95, 9.0, Vector3.ZERO)
		rohr(1.6, 0.12, Vector3(0, 9.0, 0))
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for k in 11:
			a.append(P(11.0 + k * 22.5, 0.3, 9.12))
			b.append(P(11.0 + k * 22.5, 2.65, 9.12))
		band(a, b)

	## Auf welcher Stufe steht jemand? -1 = keiner
	static func stufe_bei(l: Vector3) -> int:
		var r := Vector2(l.x, l.z).length()
		if r < 0.9 or r > 3.3:
			return -1
		var a := fposmod(rad_to_deg(atan2(l.x, -l.z)) - AB + 11.25, 360.0)
		for runde in 2:
			var i := int(a / 22.5) + runde * 16
			if absf(l.y - stufe_y(i) - 0.08) < 0.7:
				return i
		return -1

	func nah(delta: float) -> void:
		for p in main.players_node.get_children():
			var i := stufe_bei(hier(p.global_position))
			if i >= 0 and int(letzte.get(p.peer_id, -1)) != i:
				anschlagen(i)
			letzte[p.peer_id] = i
		for i in STUFEN:
			if druck[i] > 0.0:
				druck[i] = maxf(0.0, druck[i] - delta * 2.5)
				stufen[i].position.y = stufe_y(i) - 0.09 * druck[i]
		schwung = maxf(0.0, schwung - delta * 0.35)
		glocke.rotation.x = sin(uhr * 6.0) * 0.55 * schwung

	func anschlagen(i: int) -> void:
		druck[i] = 1.0
		note(LIED[i], P(AB + 22.5 * i, 2.0, stufe_y(i)), 0.0)

	func bitte(s: int, was: String, _i: int) -> void:
		var pl: Node3D = main._player(s)
		if was != "glocke" or pl == null or hier(pl.global_position).y < 8.0 or not darf(s, 13.0, 3000):
			return
		alle("glocke", [])
		sp.fertig(z, s, 5.0)
		geschenk(s, "harz", 2, "Aus der Glocke sind 2 Harz gefallen. Sie hatte wohl Schnupfen.")

	func fx(_was: String, _d: Array) -> void:
		if not hoert():
			return
		schwung = 1.0
		ton("bell", welt(GLOCKE), 4.0, 0.7)
		funken(Vector3(0, 10.6, 0.6), Color(1.0, 0.85, 0.35), 24)
		for i in STUFEN:  # die ganze Treppe spielt das Lied noch einmal
			spaeter(1.0 + i * 0.17, func(): anschlagen(i))

	func target() -> Array:
		return ["glocke"] if ich().y > 8.0 and schaut(welt(GLOCKE + Vector3(0, -1.2, 0)), 3.6, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Glocke läuten"

	func use(_t: Array) -> void:
		will("glocke")


# ================================================================ Nussknacker

class Nuss extends "res://runde_basis.gd":
	const HEBEL := Vector3(2.75, 1.2, -0.9)
	const MUND := Vector3(0, 6.75, -1.0)
	const SPRUECHE := ["Danke. Ich hatte heute erst dreihundert.", "Links zwei, drei, vier. Schmeckt nach Keller.", "Ich würde ja lächeln. Aber ich lächle schon immer.", "Kopf hoch! Meiner geht gar nicht runter.", "Hat jemand eine Zahnbürste? Eine große?"]
	var n := 0
	var pause := 0.0
	var kiefer: Node3D
	var augen: Node3D
	var hebel: Node3D
	var nuss: Node3D
	var kau := 0.0

	func bauen() -> void:
		teil("NussMann")
		rohr(2.4, 0.45, Vector3(0, 0, 0.3))
		kiste(Vector3(3.2, 9.4, 2.0), Vector3(0, 5.1, 0.2))
		rohr(0.24, 1.6, Vector3(2.75, 0, -0.9))
		kiefer = teil("NussKiefer", Vector3(0, 7.0, 0))
		augen = teil("NussAugen", Vector3(0, 8.05, -0.95))
		hebel = teil("NussHebel", HEBEL)
		nuss = teil("NussNuss", MUND)
		nuss.scale = Vector3.ONE * 0.8
		licht(Vector3(0, 7.6, -3.4), Color(1.0, 0.8, 0.55), 8.0, 1.8)

	func lauf(delta: float) -> void:
		if pause > 0.0:
			pause -= delta
			if pause <= 0.0:
				n = 0

	func nah(delta: float) -> void:
		var l := ich()
		augen.position.x = lerpf(augen.position.x, clampf(l.x * 0.03, -0.11, 0.11), minf(1.0, delta * 4.0))
		augen.position.y = 8.05 - 0.05 * clampf(1.0 - Vector2(l.x, l.z).length() / 12.0, 0.0, 1.0)
		kau = maxf(0.0, kau - delta)
		var auf := 0.75 - 0.1 * n if pause <= 0.0 else 0.0
		if kau > 0.0:
			auf = 0.5 + 0.25 * sin(uhr * 26.0)
		kiefer.position.y = lerpf(kiefer.position.y, 7.0 - auf, minf(1.0, delta * 12.0))
		hebel.rotation.z = lerpf(hebel.rotation.z, 0.45, minf(1.0, delta * 4.0))
		nuss.visible = pause <= 0.0
		if nuss.visible:
			nuss.position.y = move_toward(nuss.position.y, MUND.y, delta * 9.0)
			nuss.rotation.z = 0.2 * sin(uhr * 20.0) if kau > 0.0 else 0.0

	func bitte(s: int, was: String, _i: int) -> void:
		if was != "hebel" or pause > 0.0 or not darf(s, 8.0, 600):
			return
		n += 1
		alle("hebel", [n, randi() % SPRUECHE.size()])
		if n >= 3:
			pause = 5.0
			sp.fertig(z, s, 3.0)
			geschenk(s, "kokos", 2, "In der Nuss waren 2 Kokosnüsse. Nüsse in einer Nuss!")

	func fx(_was: String, d: Array) -> void:
		n = int(d[0])
		if n >= 3:
			pause = 5.0
		if not hoert():
			return
		hebel.rotation.z = -0.5
		ton("ratter", welt(HEBEL))
		kau = 0.45
		if n < 3:
			ton("knack", welt(MUND), 0.0, 0.8)
			sagen(["Knirsch! Die ist hart. Noch einmal!", "Knarz! Gleich hab ich sie!"][n - 1], Vector3(0, 6.0, -3.0), 2.2)
			return
		ton("bumm", welt(MUND), -2.0, 1.4)
		ton("knack", welt(MUND), 4.0, 0.6)
		funken(MUND, Color(0.85, 0.65, 0.35), 40)
		nuss.position.y = MUND.y + 5.0         # die nächste fällt gleich aus dem Hut
		for q in [-1.0, 1.0]:
			var h := teil("NussHaelfte", MUND, PI if q < 0 else 0.0)
			h.scale = Vector3.ONE * 0.8
			var tw := h.create_tween().set_parallel()
			tw.tween_property(h, "position:x", q * 3.6, 0.9)
			tw.tween_property(h, "position:z", -3.2, 0.9)
			tw.tween_property(h, "position:y", 0.2, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(h, "rotation:x", 9.0, 0.9)
			tw.chain().tween_interval(3.0)
			tw.chain().tween_callback(h.queue_free)
		spaeter(1.2, func(): sagen(SPRUECHE[int(d[1]) % SPRUECHE.size()], Vector3(0, 6.0, -3.0), 3.6))

	func stand() -> Array:
		return [n, pause]

	func setze(d: Array) -> void:
		n = int(d[0])
		pause = float(d[1])

	func target() -> Array:
		return ["hebel"] if pause <= 0.0 and schaut(welt(HEBEL + Vector3(0, 0.6, 0)), 3.8, 0.8) else []

	func prompt(_t: Array) -> String:
		return "[E] Nuss knacken (%d von 3)" % n

	func use(_t: Array) -> void:
		will("hebel")
