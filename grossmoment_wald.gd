extends RefCounted
## Update 165, Momente auf dem Waldweg: Umzug der Tiere, großer Regen mit Floß, der Baum, der weggeht. (grossmomente.gd plant, grossmoment.gd Grundklasse)
const Figuren := preload("res://figuren.gd")


## Zwölf Tiere ziehen trommelnd vorbei. Die Elefantenmutter schaut sich um: Ihr Kind sitzt am Weg und weint. Wer es anspricht, dem läuft es nach.
class Umzug extends "res://grossmoment.gd":
	const TEMPO := 0.85
	const HINTEN := 31.0      # so weit hinter der Trommel geht die Mutter
	const PLATZ_KIND := 3.4   # und so weit hinter ihr das Kind
	const TRAUER := ["Törö ...", "Mama?", "Wo sind denn alle?"]
	var tiere: Array = []     # {n, ab, art, beine, f}
	var kind: Dictionary = {}
	var kind_ort := Vector3.ZERO
	var traene := 0.0
	var schlag := 0.0
	var froh_t := -1.0

	func dauer() -> float:
		return minf(230.0, (sp.lang() + HINTEN + PLATZ_KIND) / TEMPO + 8.0)

	## [wem es nachläuft, 0 verloren 1 wieder da 2 allein hingerannt]
	func anfang() -> Array:
		return [0, 0]

	func _heim() -> Vector3:
		return sp.auf(sp.lang() * 0.62, 1.5 if int(sp.akt.saat) % 3 else -1.5)

	func _mutter_s() -> float:
		return sp.t * TEMPO - HINTEN

	func bauen() -> void:
		for s in [0.6, sp.lang() - 0.6]:
			var tor := teil("BlaetterTor")
			tor.global_position = sp.auf(s)
			tor.global_rotation.y = blick_ry(sp.richtung(s)) + (PI if s < 2.0 else 0.0)
			wachsen(tor, 1.0, 0.8)
		var ab := 0.0
		for a in ["affe", "ferkel", "ferkel", "Kapi", "frosch", "Esel", "Kitz", "pfau", "Lama", "affe2", "igel", "tukan", "elefant"]:
			tiere.append(_tier(a, HINTEN if a == "elefant" else ab))
			ab += {"affe": 2.6, "ferkel": 1.5, "Kapi": 3.0, "frosch": 1.8, "Esel": 3.2, "Kitz": 2.4, "pfau": 2.8, "Lama": 3.0, "affe2": 2.2, "igel": 1.8, "tukan": 0.5}.get(a, 2.0)
		kind = _tier("elefant", 0.0, 0.42)
		var hut := fremd("look", "Hut9", Vector3(0.1, 0.72, -0.5), kind.kopf)
		hut.scale = Vector3.ONE * 1.9
		kind_ort = _heim()

	func _tier(a: String, ab: float, gr := 1.0) -> Dictionary:
		var n := gelenk(Vector3.ZERO)
		var r := {"n": n, "ab": ab, "art": a, "beine": [], "f": {}, "gr": gr}
		match a:
			"affe", "affe2":
				r.f = Figuren.bauen(main, n, "affe", Vector3.ZERO, 0.0, 0, "")
				fremd("look", "Hut9" if a == "affe2" else "Hut0", Vector3(0, 0.44, 0), r.f.kopf).scale = Vector3.ONE * 0.8
				if a == "affe":
					var tr := fremd("spass", "Trommel", Vector3(0, 0.45, -0.52), r.f.k)
					tr.scale = Vector3.ONE * 0.85
			"ferkel":
				r["kk"] = gelenk(Vector3.ZERO, n)
				fremd("stoerer", "Ferkel", Vector3.ZERO, r.kk)
				fremd("stoerer", "FerkelKopf", Vector3(0, 0.42, -0.3), r.kk)
				fremd("stoerer", "FerkelSchwanz", Vector3(0, 0.48, 0.3), r.kk)
				for b in [[-0.12, -0.18], [0.12, -0.18], [-0.12, 0.18], [0.12, 0.18]]:
					r.beine.append(fremd("stoerer", "FerkelBein", Vector3(b[0], 0.25, b[1]), n))
			"Kapi":
				fremd("tierhof", "KapiGanz", Vector3.ZERO, n)
				fremd("tiere", "Eule", Vector3(0, 1.0, 0.1), n)
			"Esel", "Lama":
				fremd("draussen", a + "Koerper", Vector3.ZERO, n)
				for b in [[-0.15, -0.42], [0.15, -0.42], [-0.15, 0.5], [0.15, 0.5]]:
					r.beine.append(fremd("draussen", a + "Bein", Vector3(b[0], 0.74, b[1]), n))
			"Kitz":
				modell(EGLB, "Kitz", Vector3.ZERO, 0.0, n)
			"igel":
				modell(EGLB, "Igel", Vector3.ZERO, 0.0, n).scale = Vector3.ONE * 0.7
			"pfau":
				fremd("tiere", "Pfau", Vector3.ZERO, n)
				fremd("tiere", "PfauRad", Vector3(0, 0.75, 0.35), n)
			"frosch":
				fremd("band2", "Frosch", Vector3.ZERO, n).scale = Vector3.ONE * 0.8
			"tukan":
				r["kk"] = gelenk(Vector3(0, 2.9, 0), n)
				fremd("stoerer", "Tukan", Vector3.ZERO, r.kk)
				for s in ["L", "R"]:
					r.beine.append(fremd("stoerer", "TukanFluegel" + s, Vector3(0.11 if s == "L" else -0.11, 0.42, 0), r.kk))
			"elefant":
				r["kk"] = gelenk(Vector3.ZERO, n)
				teil("Elefant", Vector3.ZERO, 0.0, r.kk)
				r["kopf"] = teil("ElefantKopf", Vector3(0, 1.85, -0.98), 0.0, r.kk)
				for b in [[-0.48, -0.62], [0.48, -0.62], [-0.48, 0.72], [0.48, 0.72]]:
					r.beine.append(teil("ElefantBein", Vector3(b[0], 1.18, b[1]), 0.0, n))
		n.scale = Vector3.ONE * gr
		return r

	func _gehen(a: Dictionary, wo: Vector3, ry: float, geht: float, i: int) -> void:
		var n: Node3D = a.n
		n.global_position = wo
		n.rotation.y = lerp_angle(n.rotation.y, ry - node.rotation.y, 0.2)
		var takt: float = uhr * 5.2 / sqrt(float(a.gr)) + i * 1.3
		var s := sin(takt) * geht
		match str(a.art):
			"affe", "affe2":
				a.f.k.position.y = absf(s) * 0.12
				a.f.k.get_child(1).rotation.x = s * 0.7
				a.f.k.get_child(2).rotation.x = -s * 0.7
				var tr := maxf(0.0, sin(uhr * 12.0))
				var tl := maxf(0.0, -sin(uhr * 12.0))
				if a.art == "affe":
					a.f.arm_l.rotation = Vector3(0.7 + tl * 0.6, 0, 0.25)
					a.f.arm_r.rotation = Vector3(0.7 + tr * 0.6, 0, -0.25)
				else:
					a.f.arm_l.rotation = Vector3(2.7 + s * 0.4, 0, -0.3)
					a.f.arm_r.rotation = Vector3(2.7 - s * 0.4, 0, 0.3)
			"frosch":
				n.position.y += absf(sin(takt * 0.6)) * 0.55 * geht
			"Kapi", "Kitz", "igel", "pfau":
				n.position.y += absf(s) * 0.09
				n.rotation.z = s * 0.05
			"tukan":
				a.kk.position = Vector3(sin(uhr * 0.8) * 0.8, 2.9 + sin(uhr * 1.7) * 0.25, 0)
				a.beine[0].rotation.z = sin(uhr * 9.0) * 0.8
				a.beine[1].rotation.z = -sin(uhr * 9.0) * 0.8
			_:
				for b in a.beine.size():
					a.beine[b].rotation.x = s * 0.5 * (1.0 if b in [0, 3] else -1.0)
				if a.has("kk"):
					a.kk.position.y = absf(s) * 0.06
					a.kk.rotation.z = s * 0.025

	func nah(delta: float) -> void:
		var geht := 1.0
		var froh := maxf(0.0, sin(uhr * 9.0)) * 0.3 if froh_t >= 0.0 and froh_t < 5.0 else 0.0
		if froh_t >= 0.0:
			froh_t += delta
		for i in tiere.size():
			var a: Dictionary = tiere[i]
			var s: float = sp.t * TEMPO - float(a.ab)
			var da: bool = s > 0.4 and s < sp.lang() - 0.4
			a.n.visible = da
			if not da:
				continue
			a.n.scale = Vector3.ONE * float(a.gr) * clampf(minf(s, sp.lang() - s) * 0.6, 0.1, 1.0)
			_gehen(a, sp.auf(s, 0.25 * sin(i * 2.1)) + Vector3(0, froh, 0), blick_ry(sp.richtung(s)), geht, i)
		var mutter: Dictionary = tiere.back()
		var allein: bool = st()[1] == 0
		mutter.kopf.rotation.y = lerpf(mutter.kopf.rotation.y, (0.75 * sin(uhr * 0.9)) if allein else 0.0, delta * 3.0)
		mutter.kopf.rotation.x = lerpf(mutter.kopf.rotation.x, 0.0 if allein else 0.25 * maxf(0.0, sin(uhr * 2.0)), delta * 3.0)
		_kind(delta, mutter)
		schlag -= delta
		if schlag <= 0.0:
			schlag = 0.52
			var tr: Vector3 = tiere[0].n.global_position
			if tiere[0].n.visible and main.local_player and main.local_player.global_position.distance_to(tr) < 70.0:
				ton("conga" if int(uhr / 0.52) % 4 else "bongo", tr, 0.0, 0.85)

	func _kind(delta: float, mutter: Dictionary) -> void:
		var hin := _heim()
		var ms := _mutter_s()
		var lauf_ := false
		var schau := 0.0
		if st()[1] > 0:
			hin = sp.auf(ms - PLATZ_KIND)
			schau = blick_ry(sp.richtung(ms - PLATZ_KIND))
		elif st()[0] != 0 and main._player(st()[0]):
			var pl: Node3D = main._player(st()[0])
			var ab: Vector3 = main._flat(kind_ort - pl.global_position)
			hin = main._flat(pl.global_position) + ab.normalized() * 1.9 if ab.length() > 1.9 else kind_ort
		var w: Vector3 = main._flat(hin - kind_ort)
		if w.length() > 0.12:
			kind_ort += w.normalized() * minf(w.length(), delta * clampf(w.length() * 2.0, 1.5, 11.0))
			lauf_ = true
			schau = blick_ry(w)
		elif st()[1] == 0:
			schau = blick_ry(main._flat((main.local_player.global_position if main.local_player else mitte()) - kind_ort))
		kind.n.visible = st()[1] == 0 or (ms - PLATZ_KIND > 0.0 and ms - PLATZ_KIND < sp.lang() - 0.4)
		_gehen(kind, kind_ort + Vector3(0, 0.25 * absf(sin(uhr * 8.0)) if froh_t >= 0.0 and froh_t < 6.0 else 0.0, 0), schau, 1.0 if lauf_ else 0.0, 0)
		var traurig: bool = st()[0] == 0 and st()[1] == 0
		kind.kk.rotation.x = lerpf(kind.kk.rotation.x, 0.28 if traurig else 0.0, delta * 4.0)  # sitzt da und weint
		kind.kopf.rotation.x = lerpf(kind.kopf.rotation.x, 0.35 if traurig else 0.0, delta * 4.0)
		traene -= delta
		if traurig and traene <= 0.0 and nah_genug(90.0):
			traene = 3.4
			sagen(TRAUER[int(uhr) % 3], node.to_local(kind_ort + Vector3(0, 1.9, 0)), 2.4)
			ton("huhu", kind_ort, -2.0, 1.7)
			main.chips(kind_ort + Vector3(0, 1.0, 0), Color(0.55, 0.8, 1.0), 8)

	func lauf(_delta: float) -> void:
		if not multiplayer.is_server() or st().is_empty() or st()[1] != 0:
			return
		var pl: Node3D = main._player(st()[0]) if st()[0] != 0 else null
		if st()[0] != 0 and pl == null:
			st()[0] = 0
			sende()
		var ms := _mutter_s()
		if pl and ms > 0.0 and main._flat(pl.global_position).distance_to(sp.auf(ms)) < 6.0:
			st()[1] = 1
			sende()
			alle("da")
			geschafft()
		elif ms > sp.lang() - 9.0:
			st()[1] = 2
			sende()

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "kind" and st()[1] == 0 and st()[0] == 0 and bei(s, _heim(), 7.0):
			st()[0] = s
			sende()
			alle("mit", [s])

	func fx(was: String, _d: Array) -> void:
		if was == "mit":
			sagen("Törö! Ich komme mit!", node.to_local(kind_ort + Vector3(0, 1.9, 0)))
			ton("huhu", kind_ort, 0.0, 2.0)
			return
		froh_t = 0.0
		for a in tiere:
			if a.n.visible:
				main.chips(a.n.global_position + Vector3(0, 1.6, 0), [Color(1, 0.8, 0.3), Color(1, 0.5, 0.7), Color(0.4, 0.85, 0.8)][randi() % 3], 12)
		sagen("TÖRÖÖÖ!", node.to_local(tiere.back().n.global_position + Vector3(0, 3.9, 0)), 4.0)
		ton("huhu", tiere.back().n.global_position, 4.0, 0.6)

	func target() -> Array:
		return ["kind"] if st()[0] == 0 and st()[1] == 0 and schaut(kind_ort + Vector3(0, 0.7, 0), 5.0, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Komm mit zu Mama!"

	func use(_t: Array) -> void:
		will("kind")

	func ziel() -> Array:
		if st()[1] != 0:
			return ["", mitte()]
		if st()[0] == main._my_id():
			return ["Bring das Elefantenkind zu seiner Mama. Sie geht ganz hinten.", sp.auf(maxf(1.0, _mutter_s()))]
		return ["Ein Elefantenkind hat seine Mama verloren. Sprich es an.", _heim()] if st()[0] == 0 else ["Lauft mit! Das Elefantenkind kommt gleich zu seiner Mama.", sp.auf(maxf(1.0, _mutter_s()))]


## Der Waldweg steht unter Wasser. Ein Floß treibt langsam hindurch, und überall schwimmen Kisten.
class Regen extends "res://grossmoment.gd":
	const PEGEL := 0.72
	const WARTET := 32.0
	const KISTEN := 8
	const TEMPO := 0.8
	const DECK := Vector3(3.6, 0.3, 4.6)
	var wasser: MeshInstance3D
	var floss: AnimatableBody3D
	var kisten: Array = []
	var fahne: Node3D
	var kap: Node3D
	var platsch := 0.0
	var los := false

	func dauer() -> float:
		return minf(260.0, WARTET + (sp.lang() - 14.0) / TEMPO + 38.0)

	## [Kisten geholt (Bits), Anzahl]
	func anfang() -> Array:
		return [0, 0]

	func hoch() -> float:
		var e: float = float(sp.akt.dauer) - sp.t
		return PEGEL * smoothstep(0.0, 16.0, sp.t) * smoothstep(0.0, 13.0, e)

	func floss_s() -> float:
		return clampf(7.0 + (sp.t - WARTET) * TEMPO, 7.0, sp.lang() - 7.0)

	func kiste_ort(i: int) -> Vector3:
		var s := lerpf(12.0, sp.lang() - 9.0, (i + 0.5) / KISTEN)
		return sp.auf(s, (2.7 if (i + int(sp.akt.saat)) % 2 == 0 else -2.7) + 0.25 * sin(uhr * 0.6 + i))

	func bauen() -> void:
		_wasser()
		floss = AnimatableBody3D.new()
		floss.sync_to_physics = false
		floss.top_level = true
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = DECK
		cs.shape = b
		cs.position.y = 0.2
		floss.add_child(cs)
		node.add_child(floss)
		teil("Floss", Vector3.ZERO, 0.0, floss)
		for x in [-1.72, 1.72]:  # Geländer an der Seite, damit niemand herunterrutscht
			var g := CollisionShape3D.new()
			var gb := BoxShape3D.new()
			gb.size = Vector3(0.1, 0.8, 4.2)
			g.shape = gb
			g.position = Vector3(x, 0.7, 0)
			floss.add_child(g)
		kap = fremd("band2", "BTukan", Vector3(0.75, 0.36, -1.5), floss)
		fremd("look", "Hut2", Vector3(0, 0.98, -0.1), kap).scale = Vector3.ONE * 0.62
		for i in KISTEN:
			var k := teil("FKiste" if i % 2 == 0 else "FFass")
			k.top_level = true
			kisten.append(k)
		_floss_stellen()
		wachsen(floss.get_child(1), 1.0, 0.8)

	func _wasser() -> void:
		var quer := [-34.0, -25.0, -17.0, -8.0, 0.0, 8.0, 17.0, 25.0, 34.0]
		var stl := SurfaceTool.new()
		stl.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 0
		var i := -12.0
		while i <= sp.lang() + 12.0:
			var rand_: float = clampf(maxf(-i, i - sp.lang()) / 12.0, 0.0, 1.0)
			for q in quer:
				var r: Vector3 = sp.richtung(i)
				var p: Vector3 = sp.auf(i) + r * (i - clampf(i, 0.0, sp.lang())) + r.cross(Vector3.UP) * q
				var tief := maxf(rand_, smoothstep(20.0, 34.0, absf(q))) * 2.2
				stl.set_normal(Vector3.UP)
				stl.add_vertex(p - Vector3(0, tief, 0))
			n += 1
			i += 4.0
		for a in n - 1:
			for q in quer.size() - 1:
				var o := a * quer.size() + q
				for v in [o, o + 1, o + quer.size(), o + 1, o + quer.size() + 1, o + quer.size()]:
					stl.add_index(v)
		wasser = MeshInstance3D.new()
		wasser.mesh = stl.commit()
		wasser.material_override = main.water_mat(0.06)
		wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wasser.top_level = true
		wasser.position.y = -0.4
		node.add_child(wasser)

	func _floss_stellen() -> void:
		var s := floss_s()
		var r: Vector3 = sp.richtung(s)
		var y := maxf(0.2, hoch() + 0.02 + 0.03 * sin(uhr * 1.1))
		floss.global_transform = Transform3D(Basis(Vector3.UP, blick_ry(r)) * Basis(Vector3.RIGHT, 0.012 * sin(uhr * 0.9)), sp.auf(s) + Vector3(0, y, 0))

	func physik(_delta: float) -> void:
		_floss_stellen()

	func nah(delta: float) -> void:
		var h := hoch()
		wasser.position.y = h - 0.4 * (1.0 - h / PEGEL)
		wasser.visible = h > 0.01
		for i in kisten.size():
			if int(st()[0]) >> i & 1:
				continue
			kisten[i].global_transform = Transform3D(Basis(Vector3.UP, i * 1.3 + uhr * 0.15) * Basis(Vector3.RIGHT, 0.12 * sin(uhr * 1.4 + i)), kiste_ort(i) + Vector3(0, maxf(0.02, h - 0.34 + 0.05 * sin(uhr * 1.2 + i)), 0))
		kap.position.y = 0.36 + 0.05 * absf(sin(uhr * 4.0))
		kap.rotation.y = 0.5 * sin(uhr * 0.7)
		if not los and sp.t > WARTET - 3.0 and sp.t < WARTET + 4.0:
			los = true
			sagen("Leinen los!", node.to_local(floss.global_position + Vector3(0, 2.6, 0)), 3.0)
			ton("glocke", floss.global_position, 2.0, 1.2)
		elif sp.t < WARTET - 4.0 and int(uhr * 0.2) != int((uhr - delta) * 0.2):
			sagen("Alle an Bord! Hier wird keiner nass!", node.to_local(floss.global_position + Vector3(0, 2.6, 0)), 3.0)
		var lp = main.local_player
		if lp == null or h < 0.25 or not im_wasser(lp.global_position):
			return
		platsch -= delta * Vector2(lp.velocity.x, lp.velocity.z).length()
		if platsch < 0.0:  # Spritzer beim Waten
			platsch = 2.6
			main.chips(lp.global_position + Vector3(0, h, 0), Color(0.7, 0.9, 1.0), 8)
			ton("spritz", lp.global_position, -10.0, 1.3)

	func im_wasser(p: Vector3) -> bool:
		return p.y < 0.4 and main._flat(p).distance_to(sp.akt.p) < sp.lang() * 0.6

	func auf_floss(p: Vector3) -> bool:
		var l: Vector3 = floss.global_transform.affine_inverse() * p
		return absf(l.x) < 1.8 and absf(l.z) < 2.4 and l.y > 0.2 and l.y < 2.0

	func bitte(s: int, was: String, i: int) -> void:
		if was != "kiste" or i < 0 or i >= KISTEN or int(st()[0]) >> i & 1 or hoch() < 0.2 or not bei(s, kiste_ort(i) + Vector3(0, 1, 0), 7.5):
			return
		st()[0] = int(st()[0]) | 1 << i
		st()[1] = int(st()[1]) + 1
		sende()
		print("MP grossmoment_wald.gd:376 ", main.money)
		main.money += main.zone_value(int(main.unlocked_zone)) * main.mill_mult()
		alle("kiste", [i, int(st()[1])])
		if int(st()[1]) >= KISTEN:
			geschafft()

	## Geborgene Kisten stehen ordentlich hinten auf dem Floß
	func _stapel(n: int) -> Vector3:
		return Vector3(-1.05 + 0.7 * ((n - 1) % 4), 0.36 + 0.62 * floorf((n - 1) / 4.0), 1.95)

	func zeigen() -> void:
		if node == null or kisten.is_empty():
			return
		var n := 0
		for i in kisten.size():
			if int(st()[0]) >> i & 1:
				n += 1
				if not kisten[i].has_meta("an_bord"):
					_an_bord(kisten[i], n)

	func _an_bord(k: Node3D, n: int) -> void:
		k.set_meta("an_bord", true)
		k.top_level = false
		k.reparent(floss, true)
		var tw := k.create_tween()
		var ziel_ := _stapel(n)
		var oben := (k.position + ziel_) * 0.5 + Vector3(0, 2.4, 0)
		tw.tween_property(k, "position", oben, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(k, "rotation", Vector3.ZERO, 0.5)
		tw.tween_property(k, "position", ziel_, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(k, "scale", Vector3.ONE * 0.7, 0.3)

	func fx(_was: String, dat: Array) -> void:
		var i: int = dat[0]
		if not kisten[i].has_meta("an_bord"):
			main.chips(kisten[i].global_position + Vector3(0, 0.4, 0), Color(0.7, 0.9, 1.0), 16)
			ton("platsch", kisten[i].global_position, 0.0, 1.2)
			_an_bord(kisten[i], dat[1])
		if dat[1] == KISTEN:
			sagen("Alles geborgen! Ihr seid echte Flößer!", node.to_local(floss.global_position + Vector3(0, 2.6, 0)), 5.0)
			main.confetti_at(floss.global_position + Vector3(0, 2.5, 0))

	func target() -> Array:
		var lp = main.local_player
		if lp == null or hoch() < 0.2:
			return []
		for i in KISTEN:
			if not int(st()[0]) >> i & 1 and schaut(kiste_ort(i) + Vector3(0, hoch() + 0.1, 0), 6.5, 0.86):
				return ["kiste", i]
		if not auf_floss(lp.global_position) and schaut(floss.global_position + Vector3(0, 0.5, 0), 6.0, 0.55):
			return ["rauf"]
		return []

	func prompt(z: Array) -> String:
		return "[E] Aufs Floß klettern" if z[0] == "rauf" else "[E] Herausfischen"

	func use(z: Array) -> void:
		if z[0] == "kiste":
			will("kiste", z[1])
			return
		var lp = main.local_player
		lp.riding = false
		lp.global_position = floss.global_transform * Vector3(randf_range(-0.7, 0.7), 0.42, randf_range(-0.4, 0.4))
		lp.velocity = Vector3.ZERO
		ton("step_holz", lp.global_position, 2.0, 0.8)

	func ziel() -> Array:
		if main.local_player and auf_floss(main.local_player.global_position) or st()[1] > 0:
			for i in KISTEN:
				if not int(st()[0]) >> i & 1:
					var o := kiste_ort(i)
					if main.local_player.global_position.distance_to(o) < 30.0 or i == KISTEN - 1:
						return [tr("Fischt die Kisten aus dem Wasser: %d von %d." % [st()[1], KISTEN]), o]
		return ["Steig auf das Floß und fisch die Kisten aus dem Wasser.", floss.global_position]


## Knorz will endlich mal was anderes sehen. Unterwegs verliert er Hut, Nest und Koffer, denn er hat nur zwei Äste.
class Baum extends "res://grossmoment.gd":
	const TEMPO := 1.0
	const WACH := 7.0
	const SACHEN := ["WbHut", "WbNest", "WbKoffer"]
	const RUF := ["Halt! Mein Hut!", "Oh nein, mein Untermieter!", "Mein Koffer! Da ist meine Erde drin!"]
	const NAMEN := ["den Hut", "das Nest", "den Koffer"]
	const PLATZ := [Vector3(0, 5.0, 0), Vector3(-0.55, 4.72, -0.75), Vector3(0, -1.35, -0.3)]  # auf der Krone, in der Krone, in der Hand
	const GEDULD := 45.0
	var k: Node3D             # Körper (wippt)
	var beine: Array = []
	var arme: Array = []
	var auf_: Node3D
	var zu: Node3D
	var blueten: Node3D
	var sachen: Array = []
	var s_bild := 0.0
	var schau := 0.0
	var rufen := 0.0
	var blueht := false

	## [Phase, Weg in m, was fehlt (-1 nichts), wer es trägt, wie oft geholfen, Sekunden in dieser Phase]
	## Phase 0 wacht auf, 1 läuft, 2 wartet auf seine Sache, 3 ist angekommen
	func anfang() -> Array:
		return [0, 0.0, -1, 0, 0, 0.0]

	func _verlust(i: int) -> float:
		return sp.lang() * [0.22, 0.48, 0.74][i]

	func _liegt(i: int) -> Vector3:
		return sp.auf(_verlust(i) - 3.6, 1.5 if (i + int(sp.akt.saat)) % 2 == 0 else -1.5)

	func bauen() -> void:
		k = gelenk(Vector3.ZERO)
		var r := gelenk(Vector3(0, 0.72, 0), k)
		teil("WbKoerper", Vector3.ZERO, 0.0, r)
		teil("WbKrone", Vector3.ZERO, 0.0, r)
		blueten = teil("WbBlueten", Vector3.ZERO, 0.0, r)
		blueten.scale = Vector3.ONE * 0.01
		auf_ = teil("WbAugen", Vector3.ZERO, 0.0, r)
		zu = teil("WbAugenZu", Vector3.ZERO, 0.0, r)
		for s in [-1.0, 1.0]:
			beine.append(teil("WbBein", Vector3(0.3 * s, 0.74, 0), 0.0, k))
			arme.append(teil("WbArm", Vector3(0.5 * s, 2.0, 0), 0.0, r))
		for i in 3:
			sachen.append(teil(SACHEN[i]))
			sachen[i].top_level = true
		s_bild = st()[1]
		schau = blick_ry(sp.richtung(s_bild))
		_stellen(0.0)

	func lauf(delta: float) -> void:
		var z := st()
		if z.is_empty():
			return
		z[5] = float(z[5]) + delta
		if z[0] == 1:
			z[1] = minf(sp.lang() - 3.0, float(z[1]) + TEMPO * delta)
		if not multiplayer.is_server():
			return
		match int(z[0]):
			0:
				if z[5] > WACH:
					_phase(1)
			1:
				for i in 3:
					if z[2] == -1 and float(z[1]) >= _verlust(i) and float(z[1]) - TEMPO * delta < _verlust(i):
						z[2] = i
						z[3] = 0
						_phase(2)
						alle("weg", [i])
						return
				if float(z[1]) >= sp.lang() - 3.0:
					_phase(3)
					alle("da")
					if int(z[4]) > 0:
						geschafft()
			2:
				var pl: Node3D = main._player(z[3]) if z[3] != 0 else null
				if z[3] != 0 and pl == null:
					z[3] = 0
					sende()
				if z[5] > GEDULD:  # niemand hilft: dann bückt er sich eben selbst
					alle("zurueck", [z[2], 0])
					z[2] = -1
					z[3] = 0
					_phase(1)

	func _phase(p: int) -> void:
		st()[0] = p
		st()[5] = 0.0
		sende()

	func bitte(s: int, was: String, _i: int) -> void:
		var z := st()
		if z[0] != 2:
			return
		if was == "nimm" and z[3] == 0 and bei(s, _liegt(z[2]), 6.0):
			z[3] = s
			sende()
			alle("nimm", [z[2]])
		elif was == "gib" and z[3] == s and bei(s, sp.auf(z[1]), 7.0):
			alle("zurueck", [z[2], 1])
			z[2] = -1
			z[3] = 0
			z[4] = int(z[4]) + 1
			_phase(1)

	func fx(was: String, dat: Array) -> void:
		var o := k.global_position
		match was:
			"weg":
				sagen(RUF[dat[0]], node.to_local(o + Vector3(0, 6.6, 0)), 4.0)
				ton("huiii", o + Vector3(0, 3, 0), 0.0, 0.5)
			"nimm":
				ton("pop", _liegt(dat[0]), 0.0, 1.0)
			"zurueck":
				sagen("Danke, Kleiner!" if dat[1] else "Dann eben selbst. Autsch, mein Stamm!", node.to_local(o + Vector3(0, 6.6, 0)), 3.5)
				ton("klingel" if dat[1] else "tuer", o + Vector3(0, 2, 0), 0.0, 0.9)
				main.chips(o + Vector3(0, 4.5, 0), Color(0.45, 0.8, 0.3), 24)
			"da":
				sagen("Hier ist es schön. Hier bleibe ich.", node.to_local(o + Vector3(0, 6.6, 0)), 6.0)
				ton("bumm", o, 0.0, 0.8)
				ton("funkeln", o, 2.0, 0.8)
				main.confetti_at(o + Vector3(0, 5, 0))
				main._shake_near(o, 0.5, 25.0)

	func _stellen(delta: float) -> void:
		var z := st()
		s_bild = lerpf(s_bild, float(z[1]), minf(1.0, delta * 5.0)) if delta > 0.0 else float(z[1])
		var geht: bool = z[0] == 1
		var wartet: bool = z[0] == 2
		var hin := blick_ry(sp.richtung(s_bild)) + (PI if wartet or z[0] == 3 else 0.0)
		schau = lerp_angle(schau, hin, minf(1.0, delta * 3.5))
		var w := uhr * 5.0
		var s := sin(w) if geht else 0.0
		k.global_position = sp.auf(s_bild) + Vector3(0, absf(cos(w)) * 0.12 if geht else 0.0, 0)
		k.global_rotation = Vector3(0, schau, s * 0.07)
		k.scale = Vector3(1.0, 1.0 - 0.4 * sp.im_tor(s_bild), 1.0)  # im Zonen-Tor macht er sich klein
		if z[0] == 3:
			k.position.y = -0.55 * smoothstep(0.0, 1.2, float(z[5]))  # setzt sich, die Wurzeln gehen in die Erde
		beine[0].rotation.x = s * 0.75
		beine[1].rotation.x = -s * 0.75
		var wach: bool = z[0] > 0 or float(z[5]) > 3.0
		auf_.visible = wach and fmod(uhr, 4.3) > 0.16
		zu.visible = not auf_.visible
		var strecken: float = smoothstep(3.0, 4.2, float(z[5])) * (1.0 - smoothstep(5.4, 6.6, float(z[5]))) if z[0] == 0 else 0.0
		if z[0] == 0:
			k.rotation.z = 0.06 * sin(uhr * 8.0) * strecken
		arme[0].rotation = Vector3(-s * 0.5 + strecken * 2.6, 0, -0.25)
		arme[1].rotation = Vector3((1.35 + 0.12 * sin(uhr * 6.0)) if wartet else s * 0.5 + strecken * 2.6, 0, 0.25)  # zeigt auf das Ding
		if z[0] == 3:
			var f := absf(sin(uhr * 3.0)) * (1.0 if float(z[5]) < 9.0 else 0.0)
			arme[0].rotation = Vector3(2.4 + f * 0.4, 0, -0.5)
			arme[1].rotation = Vector3(2.4 + f * 0.4, 0, 0.5)

	func nah(delta: float) -> void:
		_stellen(delta)
		var z := st()
		var r: Node3D = k.get_child(0)
		for i in 3:
			var ding: Node3D = sachen[i]
			var sollte := Transform3D(r.global_basis, r.global_transform * PLATZ[i])
			if i == 2:
				sollte = Transform3D(r.global_basis, arme[0].global_transform * Vector3(0, -1.5, -0.25))
			if z[2] == i:
				var tr: Node3D = main._player(z[3]) if z[3] != 0 else null
				sollte = Transform3D(Basis(Vector3.UP, tr.yaw), tr.global_position + Vector3(0, 2.05, 0)) if tr else Transform3D(Basis(Vector3.UP, uhr * 0.6), _liegt(i) + Vector3(0, 0.05 + 0.12 * absf(sin(uhr * 3.0)), 0))
			var weit := ding.global_position.distance_to(sollte.origin)
			if uhr < 0.1 or weit > 25.0 or (z[2] != i and weit < 0.8):
				ding.global_transform = sollte
			else:
				ding.global_transform = Transform3D(sollte.basis, ding.global_position.lerp(sollte.origin, minf(1.0, delta * (14.0 if z[3] != 0 else 6.0))))
		if z[0] == 3 and not blueht:
			blueht = true
			blueten.create_tween().tween_property(blueten, "scale", Vector3.ONE, 2.5).set_delay(1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rufen -= delta
		if rufen <= 0.0 and nah_genug(60.0 + sp.lang()):
			rufen = 6.5
			var o := node.to_local(k.global_position + Vector3(0, 6.6, 0))
			if z[0] == 0:
				sagen("Uaaah! Achtzig Jahre stehen. Es reicht!", o, 5.0)
				ton("creak", k.global_position, 2.0, 0.6)
			elif z[0] == 2 and z[3] == 0:
				sagen(RUF[z[2]], o, 4.0)
			elif z[0] == 1:
				sagen(["Links, rechts, links ...", "Ich war noch nie hinter dieser Kurve.", "Meine Wurzeln kribbeln!"][int(uhr) % 3], o, 3.5)
		if z[0] == 1 and int(uhr * 5.0 / PI) != int((uhr - delta) * 5.0 / PI):
			ton("step_holz", k.global_position, 2.0, 0.55)
			main.chips(k.global_position + Vector3(0, 0.1, 0), Color(0.5, 0.37, 0.24), 6)

	func target() -> Array:
		var z := st()
		if z[0] != 2:
			return []
		if z[3] == 0 and schaut(_liegt(z[2]) + Vector3(0, 0.4, 0), 5.0, 0.6):
			return ["nimm"]
		if z[3] == main._my_id() and schaut(k.global_position + Vector3(0, 2.0, 0), 6.0, 0.45):
			return ["gib"]
		return []

	func prompt(z: Array) -> String:
		return ("[E] Heb %s auf" if z[0] == "nimm" else "[E] Gib ihm %s zurück") % tr(NAMEN[maxi(0, st()[2])])

	func use(z: Array) -> void:
		will(z[0])

	func ziel() -> Array:
		var z := st()
		if z[0] == 3:
			return ["", mitte()]
		if z[0] == 2:
			return [tr("Er hat etwas verloren. Heb %s auf." % tr(NAMEN[z[2]])), _liegt(z[2])] if z[3] == 0 else ["Bring es dem Baum zurück.", sp.auf(z[1])]
		return ["Geh mit dem Baum mit und hilf ihm beim Umzug.", sp.auf(z[1])]
