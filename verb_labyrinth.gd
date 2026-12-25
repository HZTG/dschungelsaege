extends RefCounted
## Update 171: Labyrinth aus Hecken. Neun mal neun Felder, jede Woche (sieben Spieltage) neu gewachsen, aber nur, wenn gerade keiner drin ist.
## In der Mitte sitzt Baldrian. Er strickt und langweilt sich. Er spielt mit dir das Nuss-Spiel: eine Nuss, drei Becher.
## Gewonnen: Lohn, und nach hinten hinaus versinken die Hecken. Drei Wollknäuel liegen in Sackgassen, ein roter Faden hilft auf dem letzten Stück.
## x() = Woche * 16 + 1 gewonnen + 2, 4, 8 Wollknäuel


class Labyrinth extends "res://verb_ding.gd":
	const N := 9
	const FELD := 2.7
	const HALB := N * FELD * 0.5
	const TISCH := Vector3(0, 0, -1.55)
	const PLATTE := 0.84
	const SITZ := Vector3(0, 0, 0.5)
	const TAUSCH := 6
	const LANGE := 1.0 + 0.55 * TAUSCH        # so lange dauert das Mischen
	const SAETZE := ["Ein Gast! Endlich! Setz dich. Ach nein, es gibt nur einen Stuhl.", "Ich habe schon alle Blätter gezählt. Zweimal.", "Weißt du, was hier gestern passiert ist? Nichts.", "Mein Schal ist jetzt vierhundert Meter lang.",
		"Die Hecken wachsen jede Woche anders. Ich finde selbst nicht mehr raus.", "Ich habe Schach gegen mich gespielt. Ich habe geschummelt."]
	var hecken: Node3D
	var woche := -1
	var plan := {}
	var knaeuel: Array = []
	var ausgang: Array = []       # [Modell, Form] der Hecken, die nach dem Sieg versinken
	var kopf: Node3D
	var arme: Array = []
	var becher: Array = []
	var nuss: Node3D
	var schal: Array = []
	var wuchs := 1.0
	var sink := 0.0
	var gaehn := 4.0
	var spiel := {}               # {s: Mischung, t: Sekunden seit Beginn, auf: Becher oder -1}
	var bis := 0                  # Host: ab hier darf man tippen (ms)
	var saat := -1                # Host: läuft gerade ein Spiel?
	var satz := 0

	# ------------------------------------------------------------ Plan

	## Felder als Vector2i (0..8), Eingang (4, 0) vorne, Mitte 3x3. Wände stehen als [Feld, 0 rechts / 1 hinten] oder am Rand.
	static func plane(w: int) -> Dictionary:
		var r := RandomNumberGenerator.new()
		r.seed = w * 9176 + 171
		var offen := {}
		var mitte_ := func(f: Vector2i) -> bool: return absi(f.x - 4) <= 1 and absi(f.y - 4) <= 1
		for fx_ in range(3, 6):
			for fy in range(3, 6):
				if fx_ < 5:
					offen[[Vector2i(fx_, fy), 0]] = true
				if fy < 5:
					offen[[Vector2i(fx_, fy), 1]] = true
		var da := {Vector2i(4, 0): true}
		var her := {}
		var stapel := [Vector2i(4, 0)]
		var ri := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		while not stapel.is_empty():
			var f: Vector2i = stapel.back()
			var wahl := ri.filter(func(v): return _drin(f + v) and not da.has(f + v) and not mitte_.call(f + v))
			if wahl.is_empty():
				stapel.pop_back()
				continue
			var n: Vector2i = f + wahl[r.randi_range(0, wahl.size() - 1)]
			offen[_wand(f, n)] = true
			da[n] = true
			her[n] = f
			stapel.append(n)
		# Tür zur Mitte: das Nachbarfeld mit dem weitesten Weg, aber nie hinten (dort geht es nach dem Sieg hinaus)
		var best := Vector2i(4, 2)
		var lang := -1
		for a in [Vector2i(4, 2), Vector2i(2, 4), Vector2i(6, 4)]:
			var n := 0
			var q: Vector2i = a
			while her.has(q):
				q = her[q]
				n += 1
			if n > lang:
				lang = n
				best = a
		offen[_wand(best, best + (Vector2i(4, 4) - best).sign())] = true
		var weg := [best]
		while her.has(weg.back()):
			weg.append(her[weg.back()])
		var enden := []
		for x_ in N:
			for y in N:
				var f := Vector2i(x_, y)
				if not mitte_.call(f) and f != Vector2i(4, 0) and f != best and ri.filter(func(v): return _drin(f + v) and offen.has(_wand(f, f + v))).size() == 1 and not (x_ == 4 and y > 5):
					enden.append(f)
		for i in range(enden.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var h = enden[i]
			enden[i] = enden[j]
			enden[j] = h
		return {"offen": offen, "weg": weg, "enden": enden, "tuer": best}

	static func _drin(f: Vector2i) -> bool:
		return f.x >= 0 and f.y >= 0 and f.x < N and f.y < N

	static func _wand(a: Vector2i, b: Vector2i) -> Array:
		var v := b - a
		return [a if v.x + v.y > 0 else b, 0 if v.x != 0 else 1]

	static func feld(f: Vector2i, y := 0.0) -> Vector3:
		return Vector3((f.x - 4) * FELD, y, (f.y - 4) * FELD)

	# ------------------------------------------------------------ Bauen

	func bits() -> int:
		return x() % 16

	func bauen() -> void:
		teil("LabBoden")
		koerper(teil("LabTor"))
		koerper(teil("LabMitte"))
		koerper(teil("Sessel", SITZ + Vector3(0, 0, 0.25)))
		koerper(teil("LabTisch", TISCH))
		teil("Baldrian", SITZ)
		kopf = gelenk(SITZ + Vector3(0, 1.92, -0.1))
		teil("BaldrianKopf", Vector3.ZERO, 0.0, kopf)
		arme = []
		for s in [-1.0, 1.0]:
			var g := gelenk(SITZ + Vector3(0.62 * s, 1.55, -0.1))
			teil("BaldrianArm" if s > 0.0 else "BaldrianArmL", Vector3.ZERO, 0.0, g)
			arme.append(g)
		becher = []
		for i in 3:
			becher.append(teil("NussBecher", TISCH + Vector3(-0.5 + 0.5 * i, PLATTE, -0.1)))
		nuss = teil("Nuss", TISCH + Vector3(0, PLATTE, -0.1))
		schal = []
		for i in 3:
			schal.append(teil("SchalStueck", SITZ + [Vector3(1.75, 0, -0.5), Vector3(2.0, 0, 0.8), Vector3(-1.9, 0, 0.7)][i], i * 1.1))
		licht(Vector3(0, 3.0, -0.6), Color(1.0, 0.78, 0.45), 9.0, 2.0)
		var l: Label3D = sp.d.schild("LABYRINTH\nWer drin ist, ist drin.", node, Vector3(0, 3.42, -HALB - 0.32), 46, Color(0.26, 0.14, 0.06), PI)
		l.line_spacing = -8.0
		l.double_sided = false
		woche = -1
		_hecken(false)

	func _hecken(wachsen: bool) -> void:
		if hecken:
			hecken.queue_free()
		hecken = gelenk(Vector3.ZERO)
		woche = x() / 16
		plan = plane(woche)
		wuchs = 0.03 if wachsen else 1.0
		var weg: Array = []        # Hecken-Stücke [Mitte, gedreht]
		ausgang = []
		for a in N + 1:
			for b in N:
				var laengs := Vector3((b - 4) * FELD, 0, (a - 4.5) * FELD)   # quer zum Eingang
				if not (a == 0 and b == 4) and not (a > 0 and a < N and plan.offen.has([Vector2i(b, a - 1), 1])):
					weg.append([laengs, 0.0, b == 4 and a >= 6])
				var hoch := Vector3((a - 4.5) * FELD, 0, (b - 4) * FELD)
				if not (a > 0 and a < N and plan.offen.has([Vector2i(a - 1, b), 0])):
					weg.append([hoch, PI * 0.5, false])
		var body := StaticBody3D.new()
		hecken.add_child(body)
		var fest_ := weg.filter(func(w): return not w[2])
		for art_ in 2:
			var teil_ := fest_.filter(func(w): return (int(w[0].x * 3.1 + w[0].z * 7.3) & 1) == art_)
			_viele("HeckeStueck%d" % art_, teil_.map(func(w): return Transform3D(Basis(Vector3.UP, w[1]), w[0])))
		for w in weg:
			var sh := BoxShape3D.new()
			sh.size = Vector3(FELD + 0.5, 5.0, 0.62)
			var cs := CollisionShape3D.new()
			cs.shape = sh
			cs.transform = Transform3D(Basis(Vector3.UP, w[1]), w[0] + Vector3(0, 2.5, 0))
			body.add_child(cs)
			if w[2]:
				ausgang.append([teil("HeckeStueck0", w[0], w[1], hecken), cs])
		# roter Faden: das letzte Stück vor der Mitte
		var faden := []
		var letzte: int = mini(plan.weg.size() - 1, 9)
		for i in letzte:
			var p := feld(plan.weg[i])
			var v: Vector3 = feld(plan.weg[i + 1]) - p
			faden.append(Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)), p + Vector3(0, 0.06, 0)))
		var zu: Vector3 = feld(plan.tuer).normalized() * -FELD
		faden.append(Transform3D(Basis(Vector3.UP, atan2(-zu.x, -zu.z)), feld(plan.tuer, 0.06)))
		_viele("Faden", faden)
		# Sackgassen: drei Wollknäuel, sonst Figuren
		knaeuel = []
		for i in plan.enden.size():
			var p := feld(plan.enden[i])
			if i < 3:
				knaeuel.append(teil("Knaeuel", p, i, hecken))
			elif i < 9:
				var offen_: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].filter(func(v): return _drin(plan.enden[i] + v) and plan.offen.has(_wand(plan.enden[i], plan.enden[i] + v)))[0]
				var v := Vector3(offen_.x, 0, offen_.y)
				teil("LabDeko%d" % ((i - 3 + woche) % 5), p - v * 0.45, atan2(-v.x, -v.z), hecken)
				rohr(0.4, 1.4, p - v * 0.45, hecken)
		sink = 1.0 if bits() & 1 else 0.0
		zeigen()

	func _viele(mesh: String, orte: Array) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh(VGLB, mesh)
		mm.instance_count = orte.size()
		for i in orte.size():
			mm.set_instance_transform(i, orte[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = main.zonen.blick_stoff
		mi.visibility_range_end = 200.0
		hecken.add_child(mi)

	## Host, alle halbe Sekunde: neue Woche, aber nie, solange jemand drin ist
	func woche_pruefen() -> void:
		var w := int(main.draussen.klima.tage()) / 7
		if x() / 16 != w and sp.offen(z) and dabei(20.0).is_empty():
			merke(w * 16)

	func zeigen() -> void:
		if woche != x() / 16:
			_hecken(true)
			return
		for i in knaeuel.size():
			knaeuel[i].visible = not bits() & (2 << i)
		for a in ausgang:
			a[1].disabled = bits() & 1 == 1

	# ------------------------------------------------------------ Bewegung

	## Wo steht welcher Becher nach t Sekunden? Rückgabe [Plätze der drei Becher]. Die Nuss liegt unter Becher 1.
	static func gemischt(s: int, t: float) -> Array:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var wo := [0.0, 1.0, 2.0]
		for i in TAUSCH:
			var u := clampf((t - 1.0 - 0.55 * i) / 0.5, 0.0, 1.0)
			var a := r.randi_range(0, 2)
			var b := (a + r.randi_range(1, 2)) % 3
			if u <= 0.0:
				break
			var h: float = wo[a]
			wo[a] = lerpf(h, wo[b], smoothstep(0.0, 1.0, u))
			wo[b] = lerpf(wo[b], h, smoothstep(0.0, 1.0, u))
			if u < 1.0:
				wo.append([a, b, u])
				break
		return wo

	func nah(delta: float) -> void:
		var l := ich()
		var weit := l.length()
		if wuchs < 1.0:
			wuchs = minf(1.0, wuchs + delta * 0.35)
			hecken.scale = Vector3(1, smoothstep(0.0, 1.0, wuchs), 1)
		sink = move_toward(sink, 1.0 if bits() & 1 else 0.0, delta * 0.4)
		for a in ausgang:
			a[0].position.y = -2.9 * sink
		if weit > 30.0:
			return
		gaehn -= delta
		var g := 0.0
		if gaehn < 1.8:
			g = sin(PI * clampf(gaehn / 1.8, 0.0, 1.0))
			if gaehn <= 0.0:
				gaehn = randf_range(9.0, 15.0)
			elif gaehn + delta >= 1.8 and spiel.is_empty():
				ton("sz_wal", welt(kopf.position), -10.0, 0.8)
				if _b_t <= 0.0 and weit < 13.0:
					sagen("Uuuaaaah ...", SITZ + Vector3(0, 3.3, 0), 1.7)
		var zu := clampf(wrapf(atan2(-(l.x - SITZ.x), -(l.z - SITZ.z)), -PI, PI), -1.1, 1.1) if weit < 6.0 else 0.0
		kopf.rotation = Vector3(0.5 * g - 0.06 * sin(uhr * 0.8), lerp_angle(kopf.rotation.y, zu, minf(1.0, delta * 3.0)), 0.05 * sin(uhr * 0.5))
		for i in 2:
			arme[i].rotation = Vector3(0.12 * sin(uhr * 6.0 + PI * i) * (0.0 if g > 0.0 else 1.0), 0, 0)
		if weit < 4.4 and not has_meta("da"):
			set_meta("da", true)
			will("hallo")
		_spiel(delta)

	func _spiel(delta: float) -> void:
		if spiel.is_empty():
			nuss.visible = true
			nuss.position = becher[1].position + Vector3(0, 0, -0.32)
			return
		spiel.t += delta
		var wo := gemischt(spiel.s, spiel.t)
		for i in 3:
			var p: Vector3 = TISCH + Vector3(-0.5 + 0.5 * wo[i], PLATTE, -0.1)
			if wo.size() > 3 and i in [wo[3][0], wo[3][1]]:  # vorne und hinten aneinander vorbei
				p.z += sin(PI * wo[3][2]) * (0.2 if i == wo[3][0] else -0.2)
			if i == 1 and spiel.t < 0.8:
				p.y += 0.4 * sin(PI * clampf(spiel.t / 0.8, 0.0, 1.0))
			if i == int(spiel.auf) or (int(spiel.auf) >= 0 and i == 1):
				p.y += 0.38
			becher[i].position = p
		nuss.position = TISCH + Vector3(-0.5 + 0.5 * wo[1], PLATTE, -0.1)
		nuss.visible = spiel.t < 0.8 or int(spiel.auf) >= 0

	# ------------------------------------------------------------ Host

	func bitte(s: int, was: String, i: int) -> void:
		if not bei(s, mitte(), 19.0):
			return
		match was:
			"hallo":
				sp.fertig(z, s, 3.0)
				alle("sag", [0])
			"red":
				satz += 1
				alle("sag", [satz % SAETZE.size()])
			"spiel":
				if (saat < 0 or Time.get_ticks_msec() > bis) and bei(s, mitte(), 6.0):  # wer erst jetzt kommt, sieht kein laufendes Spiel und fängt neu an
					saat = randi() % 1000000
					bis = Time.get_ticks_msec() + int(LANGE * 1000.0)
					alle("mischen", [saat])
			"tipp":
				if saat < 0 or i < 0 or i > 2 or Time.get_ticks_msec() < bis or not bei(s, mitte(), 6.0):
					return
				saat = -1
				alle("auf", [i, i == 1])
				if i == 1 and not bits() & 1:
					merke(x() | 1)
					var m: float = sp.geld(25.0)
					main._give_alle({"goldpilz": 1})
					main._send_team(0, "%s hat gegen Baldrian gewonnen. +%s Geld, und jeder bekommt einen Goldpilz!" % [main._pname(s), main.fmt(m)])
			"wolle":
				if i < 0 or i > 2 or bits() & (2 << i):
					return
				merke(x() | (2 << i))
				var alle_drei := bits() & 14 == 14
				var m2: float = sp.geld(12.0 if alle_drei else 4.0)
				main._send_team(0, "%s hat ein Wollknäuel gefunden. +%s Geld" % [main._pname(s), main.fmt(m2)])
				alle("wolle", [i, alle_drei])

	func fx(was: String, d: Array) -> void:
		match was:
			"sag":
				sagen(SAETZE[int(d[0]) % SAETZE.size()], SITZ + Vector3(0, 3.3, 0), 4.5)
				ton("grunz", welt(SITZ + Vector3(0, 2, 0)), -4.0, 0.7)
				gaehn = maxf(gaehn, 6.0)
			"mischen":
				spiel = {"s": int(d[0]), "t": 0.0, "auf": -1}
				sagen("Schau genau hin! Wo ist die Nuss?", SITZ + Vector3(0, 3.3, 0), 4.0)
				for i in TAUSCH:
					spaeter(1.0 + 0.55 * i, func(): ton("wusch", welt(TISCH + Vector3(0, 1, 0)), -10.0, 1.6))
			"auf":
				if spiel.is_empty():
					return
				spiel.auf = clampi(int(d[0]), 0, 2)
				var gut: bool = d[1]
				sagen("Richtig! Endlich passiert hier mal was! Hinten geht es jetzt hinaus." if gut else "Daneben! Noch mal? Bitte noch mal!", SITZ + Vector3(0, 3.3, 0), 5.0)
				ton("fanfare" if gut else "kicher", welt(TISCH), -4.0, 1.0)
				if gut:
					funken(TISCH + Vector3(0, 1.4, 0), Color(1.0, 0.82, 0.3), 24)
					ton("rumpel", welt(Vector3(0, 0, 8.0)), -2.0, 0.8)
				spaeter(3.0, func():
					spiel = {}
					for i in 3:
						becher[i].position = TISCH + Vector3(-0.5 + 0.5 * i, PLATTE, -0.1))
			"wolle":
				if d[0] < knaeuel.size():
					funken(hier(knaeuel[d[0]].global_position) + Vector3(0, 0.4, 0), Color(0.9, 0.25, 0.2), 16)
				ton("pop", main.local_player.global_position if main.local_player else mitte(), -4.0, 1.3)
				sagen("Meine Wolle! Jetzt kann ich weiterstricken!" if d[1] else "Hallo? Hat da jemand meine Wolle?", SITZ + Vector3(0, 3.3, 0), 4.0)

	# ------------------------------------------------------------ [E]

	func fertig_gemischt() -> bool:
		return not spiel.is_empty() and float(spiel.t) >= LANGE and int(spiel.auf) < 0

	func target() -> Array:
		if ich().length() > 19.0:
			return []
		for i in knaeuel.size():
			if knaeuel[i].visible and schaut(knaeuel[i].global_position + Vector3(0, 0.3, 0), 2.4, 0.8):
				return ["wolle", i]
		if ich().length() > 5.5:
			return []
		if fertig_gemischt():
			var best := -1
			var gut := 0.9
			for i in 3:
				var b: float = main.interact.blick(becher[i].global_position + Vector3(0, 0.14, 0), sp)
				if b > gut:
					gut = b
					best = i
			return ["tipp", best] if best >= 0 else []
		if spiel.is_empty() and schaut(welt(TISCH + Vector3(0, 0.95, 0)), 2.6, 0.86):
			return ["spiel"]
		return ["red"] if schaut(welt(SITZ + Vector3(0, 2.0, 0)), 4.6, 0.8) else []

	func prompt(t: Array) -> String:
		return {"wolle": "[E] Das Wollknäuel mitnehmen", "tipp": "[E] Diesen Becher hochheben", "spiel": "[E] Das Nuss-Spiel spielen", "red": "[E] Mit Baldrian reden"}[t[0]]

	func use(t: Array) -> void:
		will(t[0], t[1] if t.size() > 1 else 0)

	# ------------------------------------------------------------ Prüfen

	func selbsttest() -> Array:
		var f := []
		for w in 40:
			var p := plane(w)
			var da := {Vector2i(4, 0): true}  # jedes Feld muss vom Eingang erreichbar sein
			var liste := [Vector2i(4, 0)]
			while not liste.is_empty():
				var q: Vector2i = liste.pop_back()
				for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _drin(q + v) and not da.has(q + v) and p.offen.has(_wand(q, q + v)):
						da[q + v] = true
						liste.append(q + v)
			if da.size() != N * N or p.enden.size() < 3 or p.weg.size() < 6:
				f.append("verb labyrinth woche %d: %d Felder, %d Enden, Weg %d" % [w, da.size(), p.enden.size(), p.weg.size()])
		if str(plane(1)) != str(plane(1)) or str(plane(1)) == str(plane(2)):
			f.append("verb labyrinth mischen")
		var e := gemischt(5, 99.0)
		if e.size() != 3 or not (0.0 in e and 1.0 in e and 2.0 in e):
			f.append("verb nuss %s" % str(e))
		if main.local_player:
			main.local_player.global_position = mitte() + Vector3(0, 0.2, -2.5)
			bitte(1, "spiel", 0)
			bitte(1, "tipp", 1)
			if bits() & 1:
				f.append("verb nuss zu früh")
			bis = 0
			bitte(1, "tipp", 1)
			bitte(1, "wolle", 2)
			if bits() != 9:
				f.append("verb labyrinth stand %d" % bits())
			var w0 := x() / 16
			main.prog["klima"] = {"tage": (w0 + 1) * 7}
			woche_pruefen()
			if x() / 16 != w0:
				f.append("verb labyrinth wächst um jemanden herum")
			main.local_player.global_position = mitte() + Vector3(60, 0.2, 0)
			woche_pruefen()
			if x() != (w0 + 1) * 16:
				f.append("verb labyrinth wächst nicht")
		return f

	func bilder() -> Array:
		var frisch := func():
			sp.daten().x[str(z)] = int(main.draussen.klima.tage()) / 7 * 16
			spiel = {}
		return [["laby_tor", 0.45, Vector3(2.0, 0, -18.6), Vector3(0, 1.8, -12), 0.04, frisch], ["laby_gang", 0.45, Vector3(0, 0, -12.6), Vector3(0, 1.2, -9), -0.02, frisch],
			["laby_mitte", 0.45, Vector3(1.6, 0, -3.5), Vector3(0, 1.5, 0), 0.03, frisch],
			["laby_nuss", 0.45, Vector3(0.1, 0, -3.3), Vector3(0, 1.0, 0), -0.2, func():
				fx("mischen", [7])
				await main.get_tree().create_timer(5.0).timeout],
			["laby_oben", 0.45, Vector3(0, 14, -20), Vector3(0, 0, 0), -0.62, frisch]]
