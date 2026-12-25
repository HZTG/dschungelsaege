extends RefCounted
## Update 198 (139), neue geheime Orte: Haus auf Hühnerbeinen, Schmetterlings-Baum, Glas voller Glühwürmchen, Maulwurf, Melonen-Katapult


## Das Haus dreht dir immer den Rücken zu. Nur wer ganz still steht, darf die Tür sehen.
class HuhnHaus extends "res://ecken_neu.gd":
	const STILL := 3.0
	const OFFEN := 11.0
	var rumpf: Node3D
	var hueften: Node3D      # sinkt beim Knicks nicht mit
	var tuer: Node3D
	var beine: Array = []   # [Schenkel, Fuß]
	var ruhe := 0.0
	var letzt := Vector3.ZERO
	var offen := 0.0
	var gast := 0
	var schritt := 0.0
	var gack := 6.0

	func bauen() -> void:
		teil("Rand1")
		rumpf = gelenk(Vector3(0, 2.4, 0.6))
		teil("HuhnHaus", Vector3.ZERO, 0.0, rumpf)
		tuer = teil("HuhnTuer", Vector3(-0.87, 1.1, -1.3), 0.0, rumpf)
		kiste(Vector3(3.0, 2.7, 2.7), Vector3(0, 1.35, 0), rumpf)
		licht(Vector3(-0.4, 1.3, -2.2), Color(1.0, 0.8, 0.45), 6.0, 1.6, false, rumpf)
		hueften = gelenk(rumpf.position)
		beine = []
		for q in [-1.0, 1.0]:
			var s := teil("HuhnSchenkel", Vector3(q * 0.75, 0.0, 0), 0.0, hueften)
			beine.append([s, teil("HuhnFuss", Vector3(0, -0.9, 0.35), 0.0, s)])

	func nah(delta: float) -> void:
		var l := ich()
		offen = maxf(0.0, offen - delta)
		if offen <= 0.0 and l.length() < 9.0:
			ruhe = ruhe + delta if l.distance_to(letzt) < 0.5 * delta else 0.0
			if ruhe > STILL:
				ruhe = 0.0
				will("still")
		letzt = l
		var zu := naechster()
		if offen > 0.0:
			var p = main._player(gast)
			zu = hier(p.global_position) if p else Vector3(0, 0, -5)
		if zu.length() < 26.0:
			var blick := zu - rumpf.position
			var ziel := atan2(-blick.x, -blick.z) + (0.0 if offen > 0.0 else PI)
			var rest := angle_difference(rumpf.rotation.y, ziel)
			var dreh := clampf(rest * 2.5, -2.2, 2.2) * delta
			rumpf.rotation.y += dreh
			hueften.rotation.y = rumpf.rotation.y
			schritt = lerpf(schritt, clampf(absf(rest) * 2.0, 0.0, 1.0), minf(1.0, delta * 6.0))
		var hoch := sin(uhr * 11.0) * schritt
		beine[0][0].rotation.x = maxf(0.0, hoch) * 0.7
		beine[1][0].rotation.x = maxf(0.0, -hoch) * 0.7
		beine[0][1].rotation.x = -maxf(0.0, hoch) * 0.9
		beine[1][1].rotation.x = -maxf(0.0, -hoch) * 0.9
		var knicks := 0.0 if offen <= 0.0 else (0.18 * sin(clampf((OFFEN - offen) * 1.6, 0.0, PI)))
		rumpf.position.y = 2.4 - knicks + 0.05 * absf(hoch) + 0.03 * sin(uhr * 1.7)
		tuer.rotation.y = lerpf(tuer.rotation.y, 1.9 if offen > 0.0 and offen < OFFEN - 1.4 else 0.0, minf(1.0, delta * 5.0))
		gack -= delta
		if gack <= 0.0 and zu.length() < 26.0:
			gack = randf_range(5.0, 9.0)
			ton("huhn", welt(rumpf.position), -5.0, 0.55)
			if offen <= 0.0 and schritt > 0.4:
				sagen("Gack! Nicht so schnell!", Vector3(0, 6.9, 0.6), 2.5)

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "still" and darf(s, 11.0, 4000):
			alle("auf", [s])
			sp.fertig(z, s, 3.4)

	func fx(_was: String, d: Array) -> void:
		gast = int(d[0])
		offen = OFFEN
		if not hoert():
			return
		sagen("Gack. Du bist ja ganz ruhig. Schau ruhig herein.", Vector3(0, 6.9, 0.6), 5.0)
		ton("huhn", welt(rumpf.position), -2.0, 0.7)
		spaeter(1.6, func():
			ton("tuer", welt(rumpf.position), -4.0)
			for i in 5:
				ton("kueken", welt(rumpf.position), -10.0, 0.9 + i * 0.12)
			funken(rumpf.position + rumpf.basis * Vector3(-0.4, 1.0, -1.7), BUNT[1], 24))


## Seine Blätter sind Schmetterlinge. Wer rüttelt, steht mitten im Schwarm. Danach tragen sie andere Farben.
class FalterBaum extends "res://ecken_neu.gd":
	const N := 150
	const FLUG := 11.0
	const AST := [[Vector3(1.4, 4.1, -0.5), Vector3(2.9, 5.3, -0.9)], [Vector3(-1.3, 4.3, -0.7), Vector3(-2.7, 5.2, -1.0)], [Vector3(0.4, 4.8, 1.3), Vector3(1.0, 5.7, 2.6)], [Vector3(-0.8, 5.0, 1.1), Vector3(-1.8, 6.2, 2.1)], [Vector3(0.3, 5.2, -0.4), Vector3(0.6, 7.0, -1.0)], [Vector3(1.9, 4.7, 0.6), Vector3(3.1, 6.2, 0.9)], [Vector3(-1.2, 5.2, -1.7), Vector3(-0.9, 6.2, -2.6)], [Vector3(-2.2, 4.8, 0.5), Vector3(-3.2, 6.0, 0.9)]]
	var mm: MultiMesh
	var heim := PackedVector3Array()
	const WACH := 6
	var flug := -1.0
	var farbe := 0
	var baum: MeshInstance3D
	var dran := 0

	func bauen() -> void:
		teil("Rand3")
		baum = teil("FalterBaum")
		rohr(0.5, 4.0, Vector3.ZERO)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mm = schwarm(main.glb_mesh(NGLB, "Falter"), N, m)
		var r := RandomNumberGenerator.new()
		r.seed = z
		heim = PackedVector3Array()
		for i in N:
			var a: Array = AST[i % AST.size()]
			heim.append(a[0].lerp(a[1], r.randf_range(0.1, 1.05)) + Vector3(r.randf_range(-0.55, 0.55), r.randf_range(-0.35, 0.45), r.randf_range(-0.55, 0.55)))
		farbe = x()
		_faerben()
		for i in N:
			_setzen(i, 1.0 if i < WACH else 0.0)

	func _faerben() -> void:
		for i in N:
			mm.set_instance_color(i, BUNT[(farbe + (2 if i < WACH else (1 if i % 5 == 0 else 0))) % BUNT.size()].lightened(0.12 * (i % 3)))

	func _setzen(i: int, k: float) -> void:
		var p := heim[i]
		var schlag := 0.72 + 0.28 * sin(uhr * 1.3 + i)
		var b := Basis.from_euler(Vector3(0.9 * sin(i * 3.1), i * 1.7, 0.9 * cos(i * 2.3)))
		if k > 0.0:
			var w := uhr * (0.9 + 0.35 * sin(i * 1.9)) + i * 0.7
			var r := 2.0 + 3.6 * absf(sin(i * 5.3))
			var ziel := Vector3(cos(w) * r, 1.0 + 6.5 * absf(sin(i * 2.7 + uhr * 0.35)), sin(w) * r)
			p = p.lerp(ziel, k)
			b = b.slerp(Basis(Vector3.UP, -w + PI), k)
			schlag = lerpf(schlag, 0.2 + 0.8 * absf(sin(uhr * 13.0 + i)), k)
		mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(schlag, 1, 1) * (1.7 if i < WACH else 1.0)), p))

	func nah(delta: float) -> void:
		if flug >= 0.0:
			var alt := flug
			flug += delta
			if alt < FLUG * 0.5 and flug >= FLUG * 0.5:
				_faerben()
			var k := smoothstep(0.0, 1.4, flug) * (1.0 - smoothstep(FLUG - 3.0, FLUG, flug))
			for i in N:
				_setzen(i, 1.0 if i < WACH else k)
			baum.rotation.z = 0.03 * sin(flug * 26.0) * maxf(0.0, 1.0 - flug)
			if flug > FLUG:
				flug = -1.0
		elif ich().length() < 45.0:
			for i in 24:  # im Sitzen reicht reihum
				dran = (dran + 1) % N
				if dran >= WACH:
					_setzen(dran, 0.0)
			for i in WACH:   # Update 200: ein paar flattern immer, sonst hält man sie für Laub
				_setzen(i, 1.0)

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 5.5, int(FLUG * 1000.0)):
			merke((x() + 1) % BUNT.size())
			alle("flieg", [x()])
			sp.fertig(z, s, 4.0)

	func fx(_was: String, d: Array) -> void:
		farbe = int(d[0])
		flug = 0.0
		if hoert():
			ton("raschel", welt(Vector3(0, 3, 0)), 2.0)
			ton("fledermaus", welt(Vector3(0, 4, 0)), -4.0, 1.5)
			spaeter(2.0, func(): ton("z_kling", welt(Vector3(0, 3, 0)), -4.0, 1.2))

	func target() -> Array:
		return ["r"] if flug < 0.0 and schaut(welt(Vector3(0, 1.3, 0)), 3.2, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Am Baum rütteln"

	func use(_t: Array) -> void:
		will("r")


## Ein riesiges Einmachglas. Deckel auf: die Glühwürmchen malen ein Bild in die Luft.
class Glas extends "res://ecken_neu.gd":
	const N := 72
	const DAUER := 14.0
	var mm: MultiMesh
	var deckel: Node3D
	var auf := -1.0
	var bild_nr := 0
	var glas_licht: OmniLight3D

	func bauen() -> void:
		teil("Rand2")
		teil("GlasSockel")
		teil("GlasInnen")
		var glas := teil("GlasHuelle", Vector3.ZERO)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.78, 0.94, 1.0, 0.2)
		m.roughness = 0.05
		m.metallic_specular = 0.9
		glas.material_override = m
		glas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		deckel = teil("GlasDeckel", Vector3(0, 3.72, 0.98))
		sp.d.schild("NICHT LECKER", node, Vector3(0, 0.36, -1.82), 34, Color(0.35, 0.18, 0.08), PI)
		rohr(1.7, 0.56, Vector3.ZERO)
		rohr(1.2, 3.4, Vector3(0, 0.56, 0))
		var g := StandardMaterial3D.new()
		g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		g.vertex_color_use_as_albedo = true
		mm = schwarm(main.glb_mesh(NGLB, "Wurm"), N, g)
		for i in N:
			mm.set_instance_color(i, Color(1.0, 0.92, 0.35) if i % 3 else Color(0.75, 1.0, 0.4))
		glas_licht = licht(Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.4), 9.0, 2.0)

	## Herz, Banane, Stern: Punkt k (0 bis 1) auf dem Umriss, von vorne gesehen
	func _umriss(nr_: int, k: float) -> Vector3:
		var w := k * TAU
		if nr_ == 0:
			return Vector3(16.0 * pow(sin(w), 3.0), 13.0 * cos(w) - 5.0 * cos(2.0 * w) - 2.0 * cos(3.0 * w) - cos(4.0 * w), 0) * 0.16 + Vector3(0, 7.4, 0)
		if nr_ == 1:
			var u := k * 2.0 if k < 0.5 else 2.0 - k * 2.0
			var b := lerpf(PI * 1.08, PI * 1.92, u)
			var r := 2.9 - (0.0 if k < 0.5 else 1.15 * sin(u * PI))
			return Vector3(cos(b) * r, 9.0 + sin(b) * r, 0)
		var e := k * 10.0
		var a := floorf(e)
		var p0 := Vector2.from_angle(a * TAU / 10.0 + PI * 0.5) * (2.7 if int(a) % 2 == 0 else 1.15)
		var p1 := Vector2.from_angle((a + 1.0) * TAU / 10.0 + PI * 0.5) * (1.15 if int(a) % 2 == 0 else 2.7)
		var p := p0.lerp(p1, e - a)
		return Vector3(p.x, 7.4 + p.y, 0)

	func nah(delta: float) -> void:
		var k := 0.0
		if auf >= 0.0:
			auf += delta
			k = smoothstep(0.8, 3.6, auf) * (1.0 - smoothstep(DAUER - 3.2, DAUER - 0.6, auf))
			if auf > DAUER:
				auf = -1.0
				ton("klack", welt(deckel.position), -4.0, 0.7)
		var ziel := 1.9 if auf >= 0.0 and auf < DAUER - 0.7 else 0.0
		deckel.rotation.x = lerpf(deckel.rotation.x, ziel, minf(1.0, delta * 5.0))
		if auf < 0.0 and ich().length() > 60.0:
			return
		var ab := ich()
		var bas := Basis(Vector3.UP, atan2(-ab.x, -ab.z))  # das Bild schaut jeden an
		for i in N:
			var w := uhr * (0.5 + 0.3 * sin(i * 2.1)) + i
			var p := Vector3(cos(w) * 0.8 * absf(sin(i * 1.7)), 0.95 + 1.1 * (1.0 + sin(uhr * 0.6 + i * 1.3)), sin(w) * 0.8 * absf(cos(i * 1.1)))
			var gr := 1.0
			if k > 0.0:
				var z_ := bas * _umriss(bild_nr, float(i) / N) + Vector3(sin(uhr * 3.0 + i), cos(uhr * 2.6 + i), 0) * 0.07
				var kk := clampf(k * 1.6 - 0.6 * float(i) / N, 0.0, 1.0)
				p = p.lerp(Vector3(0, 4.3, 0), minf(1.0, kk * 2.5)).lerp(z_, smoothstep(0.3, 1.0, kk))
				gr = 1.0 + 1.7 * kk
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * gr * (0.8 + 0.3 * sin(uhr * 5.0 + i * 2.0))), p))

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 6.0, int(DAUER * 1000.0)):
			var n := x() % 3
			merke(n + 1)
			alle("auf", [n])
			sp.fertig(z, s, 5.0)

	func fx(_was: String, d: Array) -> void:
		bild_nr = int(d[0])
		auf = 0.0
		if hoert():
			ton("pop", welt(deckel.position), 2.0, 0.6)
			spaeter(1.5, func(): ton("sz_stern", welt(Vector3(0, 6, 0)), -2.0, 1.2))

	func target() -> Array:
		return ["d"] if auf < 0.0 and schaut(welt(Vector3(0, 1.9, 0)), 4.2, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Deckel aufmachen"

	func use(_t: Array) -> void:
		will("d")


## Maulwurf Moritz spielt Fangen: fünfmal antippen
class Maulwurf extends "res://ecken_neu.gd":
	const LOCH := [Vector3(0, 0, -0.6), Vector3(-3.2, 0, 0.6), Vector3(3.1, 0, 0.4), Vector3(-1.7, 0, 3.4), Vector3(2.0, 0, 3.5)]
	const SPRUCH := ["Hihi! Hier bin ich!", "Daneben! Fast.", "Ich habe den Helm auf. Sicher ist sicher.", "Du bist aber flink!", "Noch einmal!"]
	const ZIEL := 5
	var loch := 0
	var n := 0
	var m: Node3D
	var warte := 0.0
	var hoch := 0.0

	func _init() -> void:
		wach = true

	## Alle müssen dasselbe Loch kennen, auch wer später dazukommt, sonst tippt er immer daneben
	func stand() -> Array:
		return [loch]

	func setze(d: Array) -> void:
		loch = int(d[0])

	func bauen() -> void:
		teil("Rand3")
		for i in LOCH.size():
			teil("MaulHuegel", LOCH[i], i * 1.3)
			var c := CylinderShape3D.new()
			c.radius = 0.95
			c.height = 0.3
			form(c, LOCH[i] + Vector3(0, 0.1, 0))
		m = teil("Maulwurf", LOCH[loch] - Vector3(0, 1.4, 0))

	func nah(delta: float) -> void:
		warte = maxf(0.0, warte - delta)
		var ziel := 1.0 if warte <= 0.0 else 0.0
		hoch = move_toward(hoch, ziel, delta * (4.5 if ziel > 0.0 else 7.0))
		if hoch <= 0.0:
			m.position = LOCH[loch]
		var l := ich() - m.position
		if l.length() < 14.0:
			m.rotation.y = lerp_angle(m.rotation.y, atan2(-l.x, -l.z), minf(1.0, delta * 6.0))
		m.position.y = -1.5 + 2.0 * smoothstep(0.0, 1.0, hoch) + 0.05 * sin(uhr * 5.0) * hoch
		m.rotation.z = 0.08 * sin(uhr * 3.1) * hoch
		m.visible = hoch > 0.01

	func bitte(s: int, was: String, i: int) -> void:
		if was != "tipp" or i != loch or not darf(s, 9.0, 700):
			return
		n += 1
		var neu := (loch + 1 + randi() % (LOCH.size() - 1)) % LOCH.size()
		alle("weg", [neu, n, loch])
		loch = neu
		if n >= ZIEL:
			n = 0
			sp.fertig(z, s, 2.6)
			geschenk(s, "pilz", 2, "Maulwurf Moritz schenkt dir 2 Pilze aus seinem Keller.")

	func fx(_was: String, d: Array) -> void:
		var alt := int(d[2])
		loch = int(d[0])
		warte = 1.0
		if not hoert():
			return
		funken(LOCH[alt] + Vector3(0, 0.6, 0), Color(0.45, 0.3, 0.19), 16)
		ton("plumps", welt(LOCH[alt]), -2.0, 1.3)
		var zahl := int(d[1])
		spaeter(1.0, func():
			ton("erde", welt(LOCH[loch]), -2.0, 1.2)
			ton("quiek", welt(LOCH[loch]), -8.0, 1.5)
			if zahl >= ZIEL:
				sagen("Gefangen! Du bist schneller als mein Opa!", LOCH[loch] + Vector3(0, 2.7, 0), 4.5)
				bravo(LOCH[loch] + Vector3(0, 1.8, 0))
			else:
				sagen(SPRUCH[zahl % SPRUCH.size()], LOCH[loch] + Vector3(0, 2.7, 0), 2.6))

	func target() -> Array:
		return ["tipp"] if hoch > 0.8 and schaut(welt(LOCH[loch] + Vector3(0, 0.9, 0)), 2.9, 0.62) else []

	func prompt(_t: Array) -> String:
		return "[E] Antippen"

	func use(_t: Array) -> void:
		will("tipp", loch)


## Melone auflegen, warten, bis der Gong in der Mitte hängt, und los
class Katapult extends "res://ecken_neu.gd":
	const KATA := Vector3(0, 0, -1.9)
	const GONG := Vector3(0, 0, 4.2)
	const T := 0.95              # so lange fliegt die Melone
	const LADEN := 3.4
	var arm: Node3D
	var gong: Node3D
	var melone: Node3D
	var ph := 0.0
	var flug := -1.0
	var ab := 0.0
	var treffer := 0
	var klang := 0.0

	func bauen() -> void:
		teil("Rand1")
		var k := teil("KataGestell", KATA, PI)
		arm = teil("KataArm", Vector3(0, 2.0, -0.1), 0.0, k)
		kiste(Vector3(2.4, 1.0, 3.0), KATA + Vector3(0, 0.5, 0.1))
		teil("MelonenHaufen", KATA + Vector3(-2.2, 0, 0.8), 0.6)
		teil("GongGestell", GONG)
		for q in [-1.0, 1.0]:
			rohr(0.3, 5.0, GONG + Vector3(q * 2.2, 0, 0))
		gong = teil("Gong", GONG + Vector3(0, 5.0, 0))
		melone = teil("Melone", Vector3.ZERO)

	func _x_bei(p: float) -> float:
		return sin(p) * 2.5 * 0.36

	func _kelle() -> Vector3:
		return KATA + Basis(Vector3.UP, PI) * (Vector3(0, 2.0, -0.1) + Basis(Vector3.RIGHT, arm.rotation.x) * Vector3(0, 1.7, -0.45))

	func nah(delta: float) -> void:
		ph += delta * 1.5
		klang = maxf(0.0, klang - delta)
		gong.rotation.z = sin(ph) * 0.36
		gong.rotation.x = 0.3 * sin(klang * 9.0) * klang * 0.4
		var ruhe := 1.15   # Arm liegt hinten
		if flug >= 0.0:
			flug += delta
			arm.rotation.x = lerpf(ruhe, -0.25, minf(1.0, flug * 7.0)) if flug < 1.6 else lerpf(-0.25, ruhe, smoothstep(1.6, LADEN - 0.4, flug))
			var k := (flug - 0.12) / T
			melone.visible = k < 1.0 or flug > LADEN - 0.5
			if k >= 0.0 and k < 1.0:
				var a := KATA + Vector3(0, 3.7, 0.3)
				melone.position = a.lerp(GONG + Vector3(0, 2.5, -0.3), k) + Vector3(0, 2.2 * 4.0 * k * (1.0 - k), 0)
				melone.rotation.x += delta * 9.0
				return
			if ab > 0.0 and k >= 1.0:
				ab = 0.0
				_platsch()
			if flug > LADEN:
				flug = -1.0
		else:
			arm.rotation.x = ruhe
		melone.position = _kelle()

	func _platsch() -> void:
		var p := GONG + Vector3(0, 2.5, -0.3)
		funken(p, Color(0.95, 0.27, 0.3), 30)
		funken(p, Color(0.2, 0.52, 0.22), 14)
		ton("platsch", welt(p), 0.0)
		if treffer == 1:
			klang = 3.0
			ton("glocke", welt(p), 4.0, 0.8)
			sagen("GONG!", GONG + Vector3(0, 6.3, 0), 3.0)
			spaeter(0.5, func(): bravo(p + Vector3(0, 1.5, 0)))
		else:
			klang = 0.8
			ton("scheppern", welt(p), -6.0, 1.4)
			sagen("Nur der Rand! Ziel auf die Mitte.", GONG + Vector3(0, 6.3, 0), 3.0)

	func bitte(s: int, was: String, i: int) -> void:
		if was == "los" and darf(s, 8.0, 200) and Time.get_ticks_msec() - int(ms.get("k", -9999)) > int(LADEN * 1000.0):
			ms["k"] = Time.get_ticks_msec()
			var p := i / 1000.0
			var mitte_: bool = absf(_x_bei(p + (T + 0.12) * 1.5)) < 0.42
			alle("los", [p, int(mitte_)])
			if mitte_:
				sp.fertig(z, s, 2.6)

	func fx(_was: String, d: Array) -> void:
		flug = 0.0
		ab = 1.0
		ph = float(d[0])       # der Gong hängt bei allen da, wo ihn der Schütze gesehen hat
		treffer = int(d[1])
		if hoert():
			ton("schwung", welt(KATA), 2.0, 0.8)
			ton("creak", welt(KATA), -4.0, 1.3)

	func target() -> Array:
		return ["los"] if flug < 0.0 and schaut(welt(KATA + Vector3(0, 1.5, 0)), 3.8, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Melone schießen"

	func use(_t: Array) -> void:
		will("los", int(fposmod(ph, TAU) * 1000.0))
