extends RefCounted
## Update 160, Orte mit Tieren und Leuten: Ameisenstraße, scheue Tapir-Kinder, verirrter Wanderer, Seerosen-Teich.


## Eine lange Ameisenstraße läuft neben dem Waldweg her bis zum Bau. Krümel hinlegen, dann schreiben sie Danke.
class Ameisen extends "res://ecke.gd":
	const N := 110
	const SCHRITT := 0.5
	const WORT := ["##..###.#..#.#..#.###", "#.#.#.#.##.#.#.#..#..", "#.#.###.#.##.##...##.", "#.#.#.#.#..#.#.#..#..", "##..#.#.#..#.#..#.###"]
	const VOR := Vector3(0, 0, -3.6)
	var mm: MultiMesh
	var bahn := PackedVector3Array()
	var ziele := PackedVector3Array()
	var dank := -1.0
	var pos := PackedVector3Array()
	var koenigin: Node3D

	func bauen() -> void:
		teil("AmeisenBau")
		var c := ConvexPolygonShape3D.new()
		c.points = PackedVector3Array([Vector3(-2, 0, 0), Vector3(2, 0, 0), Vector3(0, 0, -2), Vector3(0, 0, 2), Vector3(-1.4, 0, 1.4), Vector3(1.4, 0, 1.4), Vector3(1.4, 0, -1.4), Vector3(-1.4, 0, -1.4), Vector3(0.4, 2.1, 0), Vector3(-0.4, 2.1, 0), Vector3(0, 2.1, 0.4)])
		form(c)
		koenigin = teil("AmeisenKoenigin", Vector3(0, 0, -1.2))
		sp.d.schild("FUTTER BITTE", node, P(24.0, 2.66, 0.55) + Vector3(0, 0, -0.05), 34, Color(0.26, 0.14, 0.06), PI)
		_bahn()
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh(EGLB, "AmeiseBlatt")
		mm.instance_count = N
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = main.zonen.blick_stoff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-50, -1, -50), Vector3(100, 3, 100))
		node.add_child(mi)
		pos.resize(N)
		for i in N:
			pos[i] = _auf_bahn(i)
		ziele = PackedVector3Array()
		for r in WORT.size():
			for s in WORT[r].length():
				if WORT[r][s] == "#":  # von vorne gelesen: rechts ist -X, oben ist hinten
					ziele.append(Vector3((10.0 - s) * 0.3, 0.02, -3.4 - r * 0.42))

	## vom Waldweg (Richtung Camp) bis ans Loch vorne im Bau, in Koordinaten des Orts
	func _bahn() -> void:
		var o: Dictionary = sp.ort(z)
		var q0: float = main._dist_c(o.weg)
		bahn = PackedVector3Array()
		var roh := PackedVector3Array()
		var q := maxf(float(main.ZR[0]) + 6.0, q0 - 42.0)
		var quer: Vector3 = main._flat(o.p - o.weg).normalized()
		while q < q0 - 1.0:
			var a: float = main.trail_angle(o.k, q)
			roh.append(hier(main._at_q(main.trail_angle(o.k, main._eucl_c(main._at_q(a, q))), q) + quer * (1.1 + 0.35 * sin(q * 0.9))))
			q += 1.5
		for p in [hier(o.weg + quer * 2.2), Vector3(0.5, 0, -6.0), Vector3(-0.3, 0, -4.0), Vector3(0, 0, -1.9)]:
			roh.append(p)
		var rest := 0.0
		for i in roh.size() - 1:
			var l := roh[i].distance_to(roh[i + 1])
			while rest < l:
				bahn.append(roh[i].lerp(roh[i + 1], rest / l))
				rest += SCHRITT
			rest -= l

	func _auf_bahn(i: int) -> Vector3:
		var f := fposmod(float(i) / N * bahn.size() + uhr * 1.1, float(bahn.size() - 1))
		var k := int(f)
		return bahn[k].lerp(bahn[k + 1], f - k) + Vector3(0.12 * sin(i * 7.0), 0.02, 0.0)

	func nah(delta: float) -> void:
		if dank >= 0.0:
			dank += delta
			if dank > 11.0:
				dank = -1.0
		var k := clampf(dank * 2.0, 0.0, 1.0) if dank >= 0.0 else 0.0
		koenigin.position = Vector3(0, 0.02, lerpf(koenigin.position.z, -2.75 if k > 0.0 else -1.2, minf(1.0, delta * 2.0)))
		koenigin.position.y += 0.08 * absf(sin(uhr * 7.0)) * k
		if ich().length() > 60.0:
			return
		for i in N:
			var ziel := _auf_bahn(i)
			if dank >= 0.0 and i < ziele.size():
				ziel = ziele[i]
			var neu := pos[i].lerp(ziel, 1.0 if dank < 0.0 and pos[i].distance_squared_to(ziel) < 0.3 else minf(1.0, delta * 2.4))
			var v := neu - pos[i]
			pos[i] = neu
			var ry := atan2(-v.x, -v.z) if v.length_squared() > 0.000004 else 0.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ry), neu))

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "krume" and dank < 0.0 and bei(s, welt(VOR), 6.0):
			alle("krume")
			sp.fertig(z, s, 3.0)

	func fx(_was: String, _d: Array) -> void:
		dank = 0.0
		wach = true
		funken(VOR + Vector3(0, 0.2, 0), Color(0.95, 0.8, 0.5), 14)
		ton("rassel", welt(VOR), -2.0, 1.6)
		spaeter(2.6, func():
			sagen("Die Königin verbeugt sich.", Vector3(0, 3.0, -1.6))
			ton("sz_stern", welt(VOR), -6.0, 1.7))

	func lauf(delta: float) -> void:
		if node == null and dank >= 0.0:
			dank = dank + delta if dank < 11.0 else -1.0
		wach = dank >= 0.0

	func target() -> Array:
		return ["krume"] if dank < 0.0 and schaut(welt(Vector3(0, 0.7, -2.2)), 4.4, 0.65) else []

	func prompt(_t: Array) -> String:
		return "[E] Krümel hinlegen"

	func use(_t: Array) -> void:
		will("krume")


## Gestreifte Tapir-Kinder: Wer rennt, verscheucht sie. Wer schleicht oder still steht, bekommt Besuch.
class Tiere extends "res://ecke.gd":
	const HEIM := [Vector3(-2.2, 0, 1.6), Vector3(1.4, 0, 2.6), Vector3(2.6, 0, 0.2), Vector3(-0.4, 0, 3.4)]
	const VERSTECK := [Vector3(-5.6, 0, 2.6), Vector3(3.2, 0, 5.4), Vector3(5.8, 0, 1.4), Vector3(-1.8, 0, 6.0)]
	const HUEFTE := [Vector3(-0.14, 0.42, -0.22), Vector3(0.14, 0.42, 0.25), Vector3(0.14, 0.42, -0.22), Vector3(-0.14, 0.42, 0.25)]  # immer zwei schräg gegenüber laufen zusammen
	var kitze: Array = []     # [Knoten, steht, liegt, vier Beine]
	var letzt := Vector3.ZERO
	var ruhe := 0.0
	var angst := 0.0
	var gemeldet := false

	func bauen() -> void:
		teil("TierPlatz")
		kitze = []
		for i in 4:
			var n := gelenk(HEIM[i])
			n.rotation.y = i * 1.9
			n.scale = Vector3.ONE * (1.0 if i > 0 else 1.25)
			var a := teil("Kitz", Vector3.ZERO, 0.0, n)
			var b := teil("KitzLiegt", Vector3.ZERO, 0.0, n)
			b.visible = false
			var beine := HUEFTE.map(func(h): return teil("KitzBein", h, 0.0, a))
			for x in beine:
				x.visibility_range_end = 40.0
			kitze.append([n, a, b, beine])
			main.laufregel.dazu(n, 1.15, {"huepft": true})   # die Mutigen kommen bis auf 1,25 m heran

	func nah(delta: float) -> void:
		var l := ich()
		var v := (l - letzt).length() / maxf(delta, 0.001)
		letzt = l
		var schleicht: bool = main.local_player != null and main.local_player.schleicht
		var da: bool = l.length() < 11.0
		if da and v > 3.0 and v < 60.0 and not schleicht:
			if angst <= 0.0 and l.length() < 8.0:
				ton("raschel", welt(Vector3(0, 0.5, 2)), 0.0, 1.3)
				ton("fledermaus", welt(Vector3(0, 0.5, 2)), -4.0, 1.0)
			angst = 3.5
			ruhe = 0.0
		else:
			angst = maxf(0.0, angst - delta)
			ruhe = ruhe + delta if da and angst <= 0.0 else 0.0
		var nah_bei := 0
		for i in 4:
			var n: Node3D = kitze[i][0]
			var ziel: Vector3 = HEIM[i]
			var tempo := 1.4
			if angst > 0.0:
				ziel = VERSTECK[i]
				tempo = 6.5
			elif ruhe > 1.0 + i * 0.7 and l.length() < 6.5:
				var ab := Vector3(n.position.x - l.x, 0, n.position.z - l.z)
				ziel = Vector3(l.x, 0, l.z) + (ab.normalized() if ab.length() > 0.1 else Vector3.RIGHT) * 1.25
				if Vector2(ziel.x, ziel.z).length() > 5.4:
					ziel = ziel.normalized() * 5.4
			var w := Vector3(ziel.x - n.position.x, 0, ziel.z - n.position.z)
			var geht: bool = w.length() > 0.15
			if geht:
				n.position += w.normalized() * minf(w.length(), tempo * delta)
				n.position.y = 0.05 * absf(sin(uhr * tempo * 3.0 + i))
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-w.x, -w.z), minf(1.0, delta * 8.0))
			else:
				n.position.y = 0.0
				if ruhe > 1.0 and l.length() < 7.0:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(-(l.x - n.position.x), -(l.z - n.position.z)), minf(1.0, delta * 4.0))
			if ruhe > 2.0 and Vector2(n.position.x - l.x, n.position.z - l.z).length() < 2.0:
				nah_bei += 1
			var liegt: bool = not geht and angst <= 0.0 and ruhe > 6.0
			kitze[i][2].visible = liegt
			kitze[i][1].visible = not liegt
			for b in 4:
				kitze[i][3][b].rotation.x = sin(uhr * tempo * 3.0 + i + (PI if b > 1 else 0.0)) * 0.6 if geht else 0.0
			# schnuppern, wenn es steht: mal rechts, mal links am Boden
			kitze[i][1].rotation.x = 0.0 if geht else -0.12 * maxf(0.0, sin(uhr * 0.9 + i * 2.1))
		if nah_bei > 0 and not gemeldet:
			gemeldet = true
			will("freund")
		elif not da:
			gemeldet = false

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "freund" and bei(s, mitte(), 9.0):
			alle("freund")
			sp.fertig(z, s)

	func fx(_was: String, _d: Array) -> void:
		sagen("Sie schnuppern an deinen Stiefeln.", Vector3(0, 2.6, 0.5))
		ton("schnurr", mitte(), 0.0, 1.5)


## Willi hat sich verlaufen. Wer ihn anspricht, bringt ihn ins Camp zurück. Unterwegs redet er ununterbrochen.
class Wanderer extends "res://ecke.gd":
	const PLATZ := Vector3(0, 0.12, -0.35)
	const WEGS := ["Ich war nicht verloren. Ich war nur woanders.", "Dieser Baum kommt mir bekannt vor. Der auch.", "Mein Kompass zeigt immer auf mein Butterbrot.",
		"Links ist da, wo der Daumen rechts ist.", "Bist du sicher? Ich auch nicht.", "Zuhause wartet mein Kaffee. Seit Dienstag."]
	var folgt := 0
	var fig: Node3D
	var beine: Array = []
	var arme: Array = []
	var spur := PackedVector3Array()
	var ort := Vector3.ZERO
	var schritt := 0.0
	var rede := 0.0
	var satz := 0
	var _wb: Label3D

	func bauen() -> void:
		teil("WandererPlatz")
		kiste(Vector3(3.0, 0.55, 0.6), Vector3(0, 0.27, -0.1))
		zeigen()

	func zeigen() -> void:
		if headless:
			return
		if fig == null and x() == 0:
			_figur()
		if fig:
			fig.visible = x() == 0 and (node != null or folgt != 0)
			if folgt == 0:
				_hinsetzen()

	func _figur() -> void:
		fig = Node3D.new()
		sp.add_child(fig)
		var r := gelenk(Vector3.ZERO, fig)
		teil("Wanderer", Vector3.ZERO, 0.0, r)
		fig.set_meta("darf_rein", true)  # sitzt auf dem Baumstamm (--u109check)
		beine = [teil("WandererBein", Vector3(-0.13, 0.64, 0), 0.0, r), teil("WandererBein", Vector3(0.13, 0.64, 0), 0.0, r)]
		arme = [teil("WandererArm", Vector3(-0.33, 1.24, 0), 0.0, r), teil("WandererArm", Vector3(0.33, 1.24, 0), 0.0, r)]
		arme[0].rotation.z = -0.2
		arme[1].rotation.z = 0.2
		_wb = main.funktionen.blase(fig, 2.6)

	func _hinsetzen() -> void:
		ort = welt(PLATZ)
		fig.global_transform = Transform3D(xf().basis, ort + Vector3(0, -0.1, 0))
		for b in beine:
			b.rotation.x = 1.4

	func zeigen_fern() -> void:
		super()
		zeigen()

	func weg_damit() -> void:
		if fig:
			fig.queue_free()
			fig = null

	func reden(text: String) -> void:
		if _wb:
			_wb.text = text
			_wb.visible = true
			rede = 3.6
			ton("kicher", ort, -10.0, 0.8)

	func lauf(delta: float) -> void:
		wach = folgt != 0
		if fig and rede > 0.0:
			rede -= delta
			if rede <= 0.0:
				_wb.visible = false
		if folgt == 0:
			if fig and fig.visible and node:
				arme[1].rotation.x = 2.6 + 0.3 * sin(uhr * 5.0) if fmod(uhr, 7.0) < 2.0 else 0.3
				if fmod(uhr, 9.0) < delta and ich().length() < 14.0:
					reden("Hallo? Ist hier das Camp? Nein? Mist.")
			return
		var p: Node3D = main._player(folgt)
		if p == null:
			folgt = 0
			zeigen()
			return
		uhr += delta if node == null else 0.0
		var pp := p.global_position
		if spur.is_empty() or spur[spur.size() - 1].distance_to(pp) > 1.0:
			spur.append(pp)
		if ort.distance_to(pp) > 40.0:  # Seilbahn, Boot, Höhle: er holt schnaufend auf
			ort = pp + Vector3(1.5, 0, 1.5)
			spur = PackedVector3Array([ort])
		var geht := false
		if spur.size() > 2:
			var ziel := spur[0]
			var w := ziel - ort
			var tempo := 5.0 + maxf(0.0, spur.size() - 6.0) * 0.8
			geht = true
			ort += w.normalized() * minf(w.length(), tempo * delta)
			if w.length() < 0.4:
				spur.remove_at(0)
			if fig and w.length() > 0.05:
				fig.rotation.y = lerp_angle(fig.rotation.y, atan2(-w.x, -w.z), minf(1.0, delta * 8.0))
		if fig:
			fig.visible = true
			fig.global_position = ort
			schritt = schritt + delta * 11.0 if geht else 0.0
			beine[0].rotation.x = 0.7 * sin(schritt)
			beine[1].rotation.x = -0.7 * sin(schritt)
			arme[0].rotation.x = -0.5 * sin(schritt)
			arme[1].rotation.x = 0.5 * sin(schritt)
			if geht and fmod(uhr, 13.0) < delta:
				reden(WEGS[satz % WEGS.size()])
				satz += 1
		if multiplayer.is_server() and main._dist_c(pp) < float(main.ZR[0]) - 6.0 and main.cave_of(pp) < 0:
			var s := folgt
			folgt = 0
			alle("daheim")
			merke(1)
			sp.fertig(z, s)

	func stand() -> Array:
		return [folgt] if folgt != 0 else []

	func setze(d: Array) -> void:
		if folgt != int(d[0]):
			fx("komm", d)

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "komm" and folgt == 0 and x() == 0 and bei(s, mitte(), 6.0):
			alle("komm", [s])

	func fx(was: String, d: Array) -> void:
		if was == "komm":
			folgt = int(d[0])
			wach = true
			ort = welt(PLATZ + Vector3(0, -0.12, -1.0))
			spur = PackedVector3Array()
			if not headless and fig == null:
				_figur()
			reden("Oh, danke! Ich folge dir. Bring mich bitte ins Camp!")
		else:
			folgt = 0
			reden("Da ist es ja! Ich wusste es die ganze Zeit.")
			if fig:
				main.chips(ort + Vector3(0, 2, 0), Color(1, 0.8, 0.3), 30)
				await get_tree().create_timer(4.0).timeout
				weg_damit()

	func target() -> Array:
		return ["komm"] if folgt == 0 and x() == 0 and schaut(welt(PLATZ + Vector3(0, 1.2, 0)), 3.6, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Den Wanderer mitnehmen"

	func use(_t: Array) -> void:
		will("komm")


## Riesen-Seerosen: von Blatt zu Blatt hüpfen, jedes klingt. Wer trocken ankommt, öffnet die große Blüte.
class Seerosen extends "res://ecke.gd":
	const BLATT := [[0.0, 4.9], [47.0, 4.7], [96.0, 4.5], [146.0, 4.4], [198.0, 4.3], [250.0, 4.2], [303.0, 3.4]]
	const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0, 2.25, 2.5]
	const OBEN := 0.42
	var blatt: Array = []     # [Knoten, Tiefe, Tempo]
	var bl: Array = []
	var herz: Node3D
	var frosch: Node3D
	var kette := {}
	var auf := 0.0
	var offen_t := 0.0
	var nass := false
	var auf_i := -1

	func bauen() -> void:
		teil("TeichRand")
		var w := teil("TeichWasser", Vector3(0, 0.1, 0))
		w.material_override = main.water_mat(0.02).duplicate()
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blatt = []
		for i in BLATT.size() + 1:
			var p := P(BLATT[i][0], BLATT[i][1], OBEN) if i < BLATT.size() else Vector3(0, OBEN, 0)
			var n := gelenk(p)
			var m := teil("Seerose", Vector3.ZERO, i * 1.3, n)
			var gr := 1.0 if i < BLATT.size() else 1.35
			m.scale = Vector3(gr, 1.0, gr)
			rohr(1.12 * gr, 0.42, p - Vector3(0, 0.42, 0))
			blatt.append([n, 0.0, 0.0])
		bl = []
		var mitte_: Node3D = blatt[BLATT.size()][0]
		for i in 8:
			var g := gelenk(Vector3(0, 0.05, 0), mitte_)
			g.rotation.y = i * TAU / 8.0
			bl.append(teil("Bluete", Vector3(0, 0, -0.25), 0.0, g))
			bl[i].scale = Vector3.ONE * 0.8
		herz = teil("BlueteHerz", Vector3(0, 0.02, 0), 0.0, mitte_)
		frosch = modell("res://models/tiere.glb", "Frosch", P(303.0, 5.6, 0.35), deg_to_rad(-303.0))
		licht(Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.5), 7.0, 1.2)

	func nah(delta: float) -> void:
		var l := ich()
		var jetzt := -1
		if l.y > OBEN - 0.2 and l.y < OBEN + 0.25:
			for i in blatt.size():
				if Vector2(l.x - blatt[i][0].position.x, l.z - blatt[i][0].position.z).length() < (1.2 if i < BLATT.size() else 1.6):
					jetzt = i
		if jetzt >= 0 and jetzt != auf_i:
			blatt[jetzt][2] = -1.6
			ton("spieluhr", welt(blatt[jetzt][0].position), -2.0, 0.8 * TOENE[jetzt])
			kette[jetzt] = true
			nass = false
			if jetzt == BLATT.size() and kette.size() >= BLATT.size():
				kette = {}
				will("trocken")
		auf_i = jetzt
		if jetzt < 0 and l.y < 0.2 and Vector2(l.x, l.z).length() < 5.9 and not nass:
			nass = true
			ton("dampf", welt(l), 2.0, 1.3)
			funken(l + Vector3(0, 0.3, 0), Color(0.6, 0.85, 1.0), 16)
			if not kette.is_empty():
				sagen("Quak! Nasse Füße gelten nicht. Noch einmal!", frosch.position + Vector3(0, 1.4, 0))
				ton("quak", welt(frosch.position))
			kette = {}
		for i in blatt.size():
			var b: Array = blatt[i]
			b[2] += (-b[1] * 60.0 - b[2] * 5.0) * delta
			b[1] = clampf(b[1] + b[2] * delta, -0.2, 0.1)
			b[0].position.y = OBEN + b[1] * 0.6 + 0.012 * sin(uhr * 1.3 + i)
		offen_t = maxf(0.0, offen_t - delta)
		auf = move_toward(auf, 1.0 if offen_t > 0.0 else 0.0, delta * 0.8)
		var k := smoothstep(0.0, 1.0, auf)
		for i in 8:
			bl[i].rotation.x = lerpf(1.35, 0.25, k)
		herz.scale = Vector3.ONE * lerpf(0.35, 0.8, k)
		frosch.position.y = 0.35 + 0.05 * absf(sin(uhr * (8.0 if _b_t > 0.0 else 1.0)))

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "trocken" and bei(s, mitte(), 4.0):
			alle("auf")
			sp.fertig(z, s)

	func fx(_was: String, _d: Array) -> void:
		offen_t = 20.0
		ton("sz_stern", mitte(), 0.0, 1.1)
		sagen("Quak! Trocken bis zur Mitte! Verbeugung!", Vector3(0, 2.6, 0))
		for i in 6:
			spaeter(0.4 + i * 0.35, func():
				ton("quak", welt(P(i * 60.0, 6.0)), -2.0, 0.8 * TOENE[i])
				funken(P(i * 60.0, 1.2, 1.0), Color(1.0, 0.65, 0.8), 14))
