extends RefCounted
## Update 171: Der Wald von unten. Zwei Tore unter riesigen Wurzeln, dazwischen ein leuchtender Gang. Man hört, wie die Bäume oben arbeiten.
## In der Mitte hängt das Herz des Waldes. Drehen alle drei Pumpräder, schlägt es kräftig, und oben wachsen ein paar Bäume sofort nach.
## x(GANG) = Spieltag * 8 + gedrehte Räder


class Tor extends "res://verb_ding.gd":
	const LOCH := Vector3(0, 1.2, 0.4)

	func bauen() -> void:
		koerper(teil("WurzelTor"))
		teil("WurzelTorGlut")
		licht(Vector3(0, 1.6, 1.0), Color(0.35, 1.0, 0.8), 8.0, 2.2, true)
		staub(Vector3(0, 0.8, -0.6), Color(0.5, 1.0, 0.8), 10, 4.0, Vector3(0, 0.45, -0.2), 1.6, 0.07, 0.0)

	func nah(delta: float) -> void:
		if fmod(uhr, 7.0) < delta and ich().length() < 24.0:
			ton("creak", welt(LOCH), -12.0, 0.4)

	func target() -> Array:
		return ["rein"] if schaut(welt(LOCH), 5.4, 0.72) and ich().z < 1.5 else []

	func prompt(_t: Array) -> String:
		return "[E] Unter die Wurzeln steigen"

	func use(_t: Array) -> void:
		var g: Node = sp.dinge[sp.GANG]
		var t: float = 0.035 if z == sp.TOR_A else 0.965
		sp.reisen(sp.GANG, g.welt(Gang.pfad(t)), g.welt(Gang.pfad(0.5)))

	func selbsttest() -> Array:
		return [] if sp.ort(sp.TOR_A).p.distance_to(sp.ort(sp.TOR_B).p) > 60.0 else ["verb tore zu nah"]

	func bilder() -> Array:
		return [["wurzeltor", 0.45, Vector3(1.8, 0, -8.6), Vector3(0, 2.2, 0), 0.06], ["wurzeltor_n", 0.97, Vector3(-1.4, 0, -6.6), Vector3(0, 1.8, 0), 0.04]] if z == sp.TOR_A else []


class Gang extends "res://verb_ding.gd":
	const RADER := [[0.27, 1.0], [0.5, -1.0], [0.73, 1.0]]
	const STAEMME := [0.1, 0.2, 0.34, 0.66, 0.8, 0.9]
	const BAEUME := [
		["Die Eiche zählt ihre Blätter. Sie ist bei viertausenddreihundertachtzehn.", "Jetzt hat sie sich verzählt."],
		["Diese Birke schnarcht mit den Wurzeln.", "Pst! Sie träumt von Regen."],
		["Gluck, gluck, gluck. Hier trinkt jemand sehr großen Durst weg.", "Und jetzt ein Bäuerchen."],
		["Die Tanne sagt: Oben zieht es.", "Sie möchte gern einen Schal."],
		["Zwei Bäume reden über dich. Sie finden dich nett.", "Bis auf die Axt."],
		["Hier summt einer ein Lied. Es hat nur einen Ton.", "Aber den kann er richtig gut."]]
	const WICHTE := ["Vorsicht! Frisches Wasser!", "Hast du meinen Eimer gesehen? Ach, da ist er ja.", "Wir tragen jeden Tag Wasser. Die Bäume sagen nie danke.", "Du bist aber groß. Bist du ein Baum?", "Dreh mal an den Rädern! Wir haben so kurze Arme."]
	const HERZ := Vector3(0, 2.7, 0)
	var rad: Array = []
	var saft: Array = []
	var wichte: Array = []
	var herz: Node3D
	var glut: OmniLight3D
	var strahlen: MeshInstance3D
	var blitz: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var dreh := [0.0, 0.0, 0.0]
	var hoch := 0.0
	var horch := [0, 0, 0, 0, 0, 0]
	var ton_t := 2.0

	## Mitte des Gangs, t 0..1. Dieselbe Kurve wie in art/verborgen.py
	static func pfad(t: float) -> Vector3:
		return Vector3(5.5 * sin(t * TAU), 0, lerpf(-32.0, 32.0, t))

	static func quer(t: float) -> Vector3:
		var v := pfad(t + 0.01) - pfad(t - 0.01)
		return Vector3(v.z, 0, -v.x).normalized()

	func rad_ort(i: int) -> Vector3:
		return pfad(RADER[i][0]) + quer(RADER[i][0]) * float(RADER[i][1]) * (5.0 if i == 1 else 2.25)

	func stamm_ort(i: int) -> Vector3:
		return pfad(STAEMME[i]) + quer(STAEMME[i]) * (2.35 if i % 2 == 0 else -2.35)

	func tag() -> int:
		return int(main.draussen.klima.tage())

	func bits() -> int:
		return x() % 8 if x() / 8 == tag() else 0

	func bauen() -> void:
		koerper(teil("Gang"))
		teil("GangGlut")
		teil("GangPilze")
		for t in [0.015, 0.985]:
			teil("GangLeiter", pfad(t), 0.0 if t < 0.5 else PI)
			licht(pfad(t) + Vector3(0, 2.4, 0), Color(0.95, 1.0, 0.8), 6.0, 2.0, true)
		saft = []
		for i in 6:
			teil("Wurzelstamm", stamm_ort(i), i * 1.3)
			rohr(0.6, 4.0, stamm_ort(i))
			for k in 3:
				saft.append(teil("Saft", stamm_ort(i)))
		rad = []
		for i in 3:
			var p := rad_ort(i)
			var zu := pfad(RADER[i][0]) - p
			var ry := atan2(-zu.x, -zu.z)
			teil("PumpFuss", p, ry)
			rohr(0.45, 1.6, p)
			var g := gelenk(p + Vector3(0, 1.25, 0) + zu.normalized() * 0.42)
			g.rotation.y = ry
			var h := gelenk(Vector3.ZERO, g)
			teil("PumpRad", Vector3.ZERO, 0.0, h)
			rad.append(h)
		koerper(teil("HerzSockel"))
		herz = gelenk(HERZ)
		teil("Herz", Vector3.ZERO, 0.0, herz)
		strahlen = teil("HerzStrahlen")
		glut = licht(HERZ, Color(1.0, 0.62, 0.4), 13.0, 2.0, true)
		for t in [0.13, 0.27, 0.38, 0.62, 0.73, 0.87]:
			licht(pfad(t) + Vector3(0, 2.0, 0), Color(0.35, 1.0, 0.85) if int(t * 100) % 2 else Color(0.62, 0.55, 1.0), 8.5, 1.7, true)
		wichte = []
		for i in 5:
			var w := teil("Wicht")
			w.scale = Vector3.ONE * (0.9 + 0.08 * i)
			wichte.append([w, 0.12 + 0.15 * i, 1.0 if i % 2 else -1.0, 0.0])
		staub(Vector3(0, 1.5, 0), Color(0.6, 1.0, 0.85), 26, 6.0, Vector3(0, 0.25, 0), 9.0, 0.05, 0.0)
		staub(pfad(0.2) + Vector3(0, 1.5, 0), Color(0.75, 0.7, 1.0), 14, 6.0, Vector3(0, 0.25, 0), 5.0, 0.05, 0.0)
		staub(pfad(0.8) + Vector3(0, 1.5, 0), Color(0.75, 0.7, 1.0), 14, 6.0, Vector3(0, 0.25, 0), 5.0, 0.05, 0.0)

	func nah(delta: float) -> void:
		var l := ich()
		var stark := 1.0 if bits() == 7 else 0.0
		hoch = move_toward(hoch, stark, delta * 0.4)
		var schlag := pow(maxf(0.0, sin(uhr * (2.2 + 1.2 * hoch))), 8.0)
		herz.scale = Vector3.ONE * (0.86 + 0.14 * hoch + (0.05 + 0.08 * hoch) * schlag)
		glut.light_energy = 1.4 + 2.2 * hoch + 1.2 * schlag
		strahlen.visible = hoch > 0.05
		for i in 6:
			blitz[i] = maxf(0.0, blitz[i] - delta * 0.4)
			var p := stamm_ort(i)
			for k in 3:
				var t := fmod(uhr * (0.16 + 0.1 * hoch + 0.25 * blitz[i]) + k / 3.0 + i * 0.17, 1.0)
				var s: Node3D = saft[i * 3 + k]
				s.position = p + Vector3(0.44 * sin(t * 9.0 + i), 0.2 + 3.5 * t, 0.44 * cos(t * 9.0 + i))
				s.scale = Vector3.ONE * (0.7 + 0.5 * blitz[i] + 0.3 * hoch) * sin(PI * clampf(t * 1.1, 0.0, 1.0))
		for i in 3:
			if dreh[i] > 0.0:
				dreh[i] = maxf(0.0, dreh[i] - delta)
				rad[i].rotation.z += delta * 5.0
			elif bits() & (1 << i):
				rad[i].rotation.z += delta * 0.8
		for w in wichte:
			_wicht(w, l, delta)
		ton_t -= delta
		if ton_t <= 0.0 and l.length() < 45.0:
			ton_t = randf_range(2.6, 6.0)
			var wo := l + Vector3(randf_range(-6, 6), 4.0, randf_range(-6, 6))
			ton(["creak", "z_tropf", "rumpel", "klopf"][randi() % 4], welt(wo), -9.0, randf_range(0.35, 0.7))

	## Wurzelwicht: trägt Wasser den Gang entlang, bleibt vor Leuten stehen und schaut hoch
	func _wicht(w: Array, l: Vector3, delta: float) -> void:
		var m: Node3D = w[0]
		var steht := m.position.distance_to(l) < 2.2
		if not steht:
			w[1] += w[2] * delta * 0.018
			if w[1] > 0.95 or w[1] < 0.05:
				w[2] = -w[2]
				w[1] = clampf(w[1], 0.05, 0.95)
		var mitte_ := absf(w[1] - 0.5) < 0.075
		var ab: float = 3.1 if mitte_ else 1.05
		w[3] = lerpf(w[3], ab, minf(1.0, delta * 1.4))
		var p: Vector3 = pfad(w[1]) + quer(w[1]) * w[3]
		m.position = p + Vector3(0, 0.0 if steht else 0.09 * absf(sin(uhr * 7.0 + w[1] * 40.0)), 0)
		var v: Vector3 = (l - p) if steht else (pfad(w[1] + 0.01 * w[2]) - pfad(w[1]))
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 6.0))
		m.rotation.z = 0.0 if steht else 0.08 * sin(uhr * 7.0 + w[1] * 40.0)

	func bitte(s: int, was: String, i: int) -> void:
		if not bei(s, mitte(), 45.0):
			return
		match was:
			"drin":
				sp.fertig(z, s, 2.5)
			"rad":
				if i < 0 or i > 2 or bits() & (1 << i):
					return
				merke(tag() * 8 + (bits() | (1 << i)))
				alle("rad", [i])
				if bits() == 7:
					var m: float = sp.geld(14.0)
					for p in dabei(45.0):
						main._give(p.peer_id, "harz", 3)
					var n := _wachsen()
					main._send_team(0, "Das Herz des Waldes schlägt kräftig! Oben wachsen %d Bäume nach. +%s Geld" % [n, main.fmt(m)])
					alle("herz")
			"horch":
				if i >= 0 and i < 6:
					horch[i] += 1
					alle("horch", [i, horch[i] % 2])
			"wicht":
				if i >= 0 and i < 5:
					alle("wicht", [i, randi() % WICHTE.size()])

	## Host: rund um beide Tore stehen bis zu zwölf gefällte Bäume wieder auf, aber nicht dort, wo gerade jemand ist
	func _wachsen() -> int:
		var n := 0
		for tor in [sp.TOR_A, sp.TOR_B]:
			var c: Vector3 = sp.ort(tor).p
			var k0 := Vector2i(floori(c.x / main.CHUNK), floori(c.z / main.CHUNK))
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), []):
						if n < 12 and main.t_state[i] == 1 and not main.players_node.get_children().any(func(p): return p.global_position.distance_to(main.tree_pos(i)) < 5.0):
							main.regrow.rpc(i)
							n += 1
		return n

	func fx(was: String, d: Array) -> void:
		match was:
			"rad":
				var i := clampi(int(d[0]), 0, 2)
				dreh[i] = 2.5
				ton("ratter", welt(rad_ort(i)), 0.0, 0.8)
				sagen(["Gluck, gluck, gluck!", "Es läuft!", "Das Wasser steigt in die Wurzeln."][i], rad_ort(i) + Vector3(0, 2.5, 0))
				funken(rad_ort(i) + Vector3(0, 1.3, 0), Color(0.4, 1.0, 0.9), 16)
			"herz":
				ton("z_kling", welt(HERZ), 2.0, 0.8)
				ton("sz_stern", welt(HERZ), 0.0, 0.8)
				main._shake_near(welt(HERZ), 0.2, 40.0)
				for i in 6:
					blitz[i] = 1.0
					spaeter(0.3 * i, func(): funken(stamm_ort(i) + Vector3(0, 2.0, 0), Color(0.5, 1.0, 0.8), 16))
			"horch":
				var i: int = clampi(int(d[0]), 0, 5)
				blitz[i] = 1.0
				var p: Vector3 = stamm_ort(i)
				sagen(BAEUME[i][1 - int(d[1]) % 2], p + (pfad(STAEMME[i]) - p) * 0.4 + Vector3(0, 2.5, 0), 5.0)
				ton(["creak", "sz_schnarch", "z_tropf", "z_wind", "creak", "sz_wal"][i], welt(p), -3.0, 0.7)
			"wicht":
				var w: Node3D = wichte[clampi(int(d[0]), 0, 4)][0]
				sagen(WICHTE[int(d[1]) % WICHTE.size()], w.position + Vector3(0, 1.5, 0), 4.0)
				ton("quiek", w.global_position, -6.0, 1.6)

	func target() -> Array:
		var l := ich()
		if l.length() > 45.0:
			return []
		if not has_meta("drin"):
			set_meta("drin", true)
			will("drin")
		for t in [0.015, 0.985]:
			if schaut(welt(pfad(t) + Vector3(0, 1.5, 0)), 2.6, 0.8):
				return ["raus", 0 if t < 0.5 else 1]
		for i in 3:
			if not bits() & (1 << i) and schaut(welt(rad_ort(i) + Vector3(0, 1.25, 0)), 2.8, 0.8):
				return ["rad", i]
		for i in 5:
			if wichte[i][0].position.distance_to(l) < 2.4 and schaut(wichte[i][0].global_position + Vector3(0, 0.4, 0), 2.4, 0.86):
				return ["wicht", i]
		for i in 6:
			if schaut(welt(stamm_ort(i) + Vector3(0, 1.5, 0)), 2.5, 0.8):
				return ["horch", i]
		return []

	func prompt(t: Array) -> String:
		return {"raus": "[E] Nach oben klettern", "rad": "[E] Am Pumprad drehen", "wicht": "[E] Den Wurzelwicht grüßen", "horch": "[E] Ein Ohr an die Wurzel halten"}[t[0]]

	func use(t: Array) -> void:
		if t[0] == "raus":
			var o: Node = sp.dinge[sp.TOR_A if t[1] == 0 else sp.TOR_B]
			sp.reisen(o.z, o.welt(Vector3(0, 0, -4.8)), o.welt(Vector3(0, 0, -12.0)))
		else:
			will(t[0], t[1])

	func selbsttest() -> Array:
		var f := []
		if main.local_player:
			main.local_player.global_position = mitte() + Vector3(0, 0.3, 3.0)
			var g: float = main.money
			for i in [0, 0, 1, 2, 9]:
				bitte(1, "rad", i)
			var h: float = main.money
			bitte(1, "rad", 1)
			if bits() != 7 or h <= g or main.money != h:
				f.append("verb pumpen %d" % bits())
		for i in 6:
			for k in 3:
				if stamm_ort(i).distance_to(rad_ort(k)) < 1.6:
					f.append("verb wurzel %d an rad %d" % [i, k])
		return f

	func bilder() -> Array:
		var leer := func(): sp.daten().x[str(z)] = 0
		var voll := func():
			sp.daten().x[str(z)] = tag() * 8 + 7
			hoch = 1.0
		return [["gang_a", 0.45, pfad(0.05), pfad(0.16), 0.0, leer], ["gang_b", 0.45, pfad(0.4), pfad(0.5), 0.12, leer],
			["gang_herz", 0.45, pfad(0.415), pfad(0.5), 0.1, voll], ["gang_rad", 0.45, pfad(0.235), rad_ort(0), -0.02, leer]]
