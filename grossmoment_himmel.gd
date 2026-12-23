extends RefCounted
## Update 165, Momente vom Himmel: die Riesen-Axt und die stille Nacht. (grossmomente.gd plant, grossmoment.gd Grundklasse)


## Eine riesige Axt fällt vom Himmel und steckt fest. Alle ziehen an den Seilen. Kommt sie frei, dreht sie eine Runde und fällt die Bäume rundherum.
class Axt extends "res://grossmoment.gd":
	const FALL := 7.0
	const GR := 4.3
	const RUNDE := 2.6           # Sekunden für die Drehung
	const BAEUME := 10
	const HIN := Vector3(0, -0.707, -0.707)      # dahin zeigt die Schneide, der Stiel ragt schräg nach vorn oben
	const STIEL := Vector3(0, 0.707, -0.707)
	const FUSS := Vector3(0, -1.1, 0.9)
	var ax: Node3D
	var mi: MeshInstance3D
	var krater: Node3D
	var schatten: MeshInstance3D
	var seile: Array = []
	var ruck := 0.0
	var zug := 0.0
	var gelandet := false
	var frei_t := -1.0
	var ms := {}

	## [Züge, frei]
	func anfang() -> Array:
		return [0, 0]

	func noetig() -> int:
		return 8 + 6 * maxi(1, main.players_node.get_child_count())

	## hier hängt Seil i am Stiel
	static func am_stiel(i: int) -> Vector3:
		return FUSS - HIN * 0.92 * GR + STIEL * GR * [0.95, 1.38, 1.8][i]

	func bauen() -> void:
		ax = gelenk(Vector3.ZERO)
		mi = modell("res://models/koennen.glb", "RiesenAxt", Vector3.ZERO, 0.0, ax)
		mi.visibility_range_end = 400.0
		mi.basis = Basis(HIN, -STIEL, HIN.cross(-STIEL)) * Basis.from_scale(Vector3.ONE * GR)
		mi.position = FUSS
		krater = teil("Krater")
		krater.visible = false
		schatten = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.02
		cm.radial_segments = 20
		schatten.mesh = cm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.05, 0.04, 0.03, 0.55)
		schatten.material_override = m
		schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		schatten.position.y = 0.05
		node.add_child(schatten)
		for i in 3:
			var s := gelenk(am_stiel(i))
			var l: float = am_stiel(i).y - 1.35
			teil("Seil", Vector3.ZERO, 0.0, s).scale = Vector3(1.3, l, 1.3)
			teil("SeilGriff", Vector3(0, -l, 0), 0.0, s)
			s.visible = false
			seile.append(s)
		if sp.t > FALL + 1.0:
			_landen(false)
		nah(0.0)

	func _landen(laut: bool) -> void:
		gelandet = true
		schatten.visible = false
		krater.visible = true
		kiste(Vector3(1.0, 5.0, 3.4), Vector3(0, 1.6, 0.6)).set_meta("axt", true)
		for s in seile:
			s.visible = true
			wachsen(s, 1.0, 0.6, 0.4)
		if not laut:
			return
		var o := mitte()
		ton("bumm", o, 9.0, 0.45)
		ton("amboss", o, 5.0, 0.45)
		main._shake_near(o, 2.2, 90.0)
		main.faehig.wolke("DampfWolke", o + Vector3(0, 0.4, 0), 24, 1.6, 9.0, Color(0.85, 0.74, 0.56))
		main.faehig.wolke("SchollePur", o + Vector3(0, 0.4, 0), 20, 0.5, 13.0, Color.WHITE, -18.0)

	func nah(delta: float) -> void:
		ruck = move_toward(ruck, 0.0, delta * 1.6)
		zug = lerpf(zug, float(st()[0]) / noetig(), minf(1.0, delta * 5.0))
		if st()[1] == 1:
			_runde(delta)
			return
		if sp.t < FALL:
			var u := clampf(sp.t / FALL, 0.0, 1.0)
			ax.position.y = 105.0 * (1.0 - u * u * u)
			ax.rotation = Vector3((1.0 - u) * 14.0, 0, 0)
			schatten.scale = Vector3(0.4 + 4.2 * u, 1, 0.4 + 4.2 * u)
			if int(sp.t * 1.6) != int((sp.t - delta) * 1.6):
				ton("wusch", mitte() + Vector3(0, 8, 0), 4.0 + 4.0 * u, 0.4 + 0.5 * u)
			var lp = main.local_player
			if lp and sp.t > 3.0:  # niemand steht darunter: die Luft schiebt sanft zur Seite
				var weg: Vector3 = main._flat(lp.global_position - mitte())
				if weg.length() < 6.5:
					lp.push = (weg.normalized() if weg.length() > 0.2 else Vector3.RIGHT) * 9.0
			return
		if not gelandet:
			_landen(true)
		ax.position.y = 0.75 * zug
		ax.rotation = Vector3(0.10 * zug + 0.05 * ruck * sin(uhr * 38.0), 0, 0.045 * ruck * sin(uhr * 31.0) + 0.02 * sin(uhr * 1.3))
		for i in 3:
			seile[i].position = ax.transform * am_stiel(i)
			seile[i].rotation = Vector3(0.05 * sin(uhr * 1.1 + i) + 0.25 * ruck, 0, 0.05 * cos(uhr * 1.3 + i))

	## Frei! Hochspringen, einmal flach im Kreis (die Bäume fallen nach außen), dann zurück in den Himmel
	func _runde(delta: float) -> void:
		frei_t = maxf(frei_t, 0.0) + delta
		if krater.visible and frei_t < 1.0:
			for c in node.find_children("*", "StaticBody3D", false, false):
				c.queue_free()
		for s in seile:
			s.visible = false
		var hoch := smoothstep(0.0, 0.7, frei_t)
		var u := clampf((frei_t - 0.7) / RUNDE, 0.0, 1.0)
		var fort := clampf((frei_t - 0.9 - RUNDE) / 1.6, 0.0, 1.0)
		ax.position.y = 0.75 + 2.6 * hoch + 130.0 * fort * fort
		ax.rotation = Vector3(0.6 * hoch * (1.0 - fort), TAU * (u * u * (3.0 - 2.0 * u)) + fort * 9.0, 0)
		ax.visible = fort < 1.0
		if u > 0.0 and u < 1.0 and int(frei_t * 5.0) != int((frei_t - delta) * 5.0):
			ton("wusch", mitte() + Vector3(0, 3, 0), 6.0, 0.55)

	func lauf(_delta: float) -> void:
		if multiplayer.is_server() and sp.fertig_t < 0.0 and st()[1] == 0 and sp.t > float(sp.akt.dauer) - 6.0:
			st()[1] = 1  # niemand hat sie frei bekommen: sie fliegt von allein wieder weg
			sende()

	func bitte(s: int, was: String, _i: int) -> void:
		if was != "zieh" or st()[1] != 0 or sp.t < FALL or not bei(s, mitte(), 10.0) or Time.get_ticks_msec() - int(ms.get(s, -9999)) < 380:
			return
		ms[s] = Time.get_ticks_msec()
		st()[0] = int(st()[0]) + 1
		alle("zieh", [st()[0]])
		if int(st()[0]) >= noetig():
			st()[1] = 1
			alle("frei")
			geschafft()
			_faellen(s)
		sende()

	## Host: die nächsten Bäume im Kreis fallen nach außen, während die Axt vorbeikommt
	func _faellen(s: int) -> void:
		var o := mitte()
		var liste: Array = main._trees_near(o, 13.5).filter(func(i): return main.t_zone[i] >= 1 and main.t_zone[i] <= main.unlocked_zone and i != main.stur.baum)
		liste.sort_custom(func(a, b): return main.tree_pos(a).distance_to(o) < main.tree_pos(b).distance_to(o))
		liste = liste.slice(0, BAEUME)
		await sp.get_tree().create_timer(1.3).timeout
		for i in liste:
			if not main.in_game:
				return
			if main.t_state[i] == 0:
				main._umgerissen(i, main._flat(main.tree_pos(i) - o).normalized(), s, 99)
			await sp.get_tree().create_timer(0.16).timeout

	func fx(was: String, _d: Array) -> void:
		if was == "zieh":
			ruck = 1.0
			ton("creak", mitte() + Vector3(0, 1, 0), 2.0, 0.7 + 0.5 * zug)
			funken(Vector3(0, 0.3, 0.6), Color(0.55, 0.4, 0.26), 12)
		else:
			ton("fall", mitte(), 6.0, 0.7)
			main._shake_near(mitte(), 1.2, 60.0)
			funken(Vector3(0, 0.8, 0), Color(0.6, 0.45, 0.3), 40)

	func _seil() -> int:
		for i in 3:
			if schaut(welt(Vector3(0, 1.35, am_stiel(i).z)), 3.6, 0.5):
				return i
		return -1

	func target() -> Array:
		return ["zieh"] if gelandet and st()[1] == 0 and _seil() >= 0 else []

	func prompt(_t: Array) -> String:
		return "[E] Zieh am Seil!"

	func use(_t: Array) -> void:
		will("zieh")

	func ziel() -> Array:
		if sp.t < FALL:
			return ["Schau nach oben!", mitte()]
		return [tr("Zieht an den Seilen, bis die Axt frei ist: %d von %d." % [st()[0], noetig()]), welt(Vector3(0, 0, -3.5))] if st()[1] == 0 else ["", mitte()]


## Es wird still. Vierzehn Sterne fallen auf den Waldweg. Jeder klingt nach, und oben am Himmel setzen sie sich zu einem Baum zusammen.
class Stille extends "res://grossmoment.gd":
	const N := 14
	const LIED := [67, 69, 67, 64, 67, 69, 67, 64, 74, 74, 71, 72, 72, 67]           # "Stille Nacht" (1818, gemeinfrei)
	const DAUERN := [1.5, 0.5, 1.0, 2.6, 1.5, 0.5, 1.0, 2.6, 2.0, 1.0, 2.6, 2.0, 1.0, 2.6]
	const BILD := [Vector2(0, 11), Vector2(-1.7, 8.6), Vector2(1.7, 8.6), Vector2(-0.9, 8.3), Vector2(0.9, 8.3), Vector2(-3.1, 5.4), Vector2(3.1, 5.4), Vector2(-1.6, 5.1),
		Vector2(1.6, 5.1), Vector2(-4.6, 1.8), Vector2(4.6, 1.8), Vector2(-0.9, 1.6), Vector2(0.9, 1.6), Vector2(0, -0.6)]
	var sterne: Array = []
	var stimme: AudioStreamPlayer
	var toene := {}
	var schlafen: Array = []
	var spiel_t := -1.0
	var spiel_i := 0

	## [geholt (Bits), Anzahl]
	func anfang() -> Array:
		return [0, 0]

	func _wo(i: int) -> Vector3:
		return sp.auf(lerpf(3.0, sp.lang() - 3.0, float((i * 5 + int(sp.akt.saat)) % N) / (N - 1)), 1.3 * sin(i * 2.3 + float(int(sp.akt.saat) % 7)))

	func _landet(i: int) -> float:
		return 9.0 + i * 1.6

	func bauen() -> void:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.85, 0.45, 0.16)
		var strahl := CylinderMesh.new()
		strahl.top_radius = 0.05
		strahl.bottom_radius = 0.42
		strahl.height = 5.0
		strahl.radial_segments = 8
		strahl.cap_top = false
		strahl.cap_bottom = false
		for i in N:
			var n := gelenk(Vector3.ZERO)
			var s := teil("Stern", Vector3.ZERO, 0.0, n)
			s.visibility_range_end = 400.0
			var l := MeshInstance3D.new()
			l.mesh = strahl
			l.material_override = m
			l.position.y = 2.2
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(l)
			n.set_meta("oben", 1.0 if int(st()[0]) >> i & 1 else 0.0)
			sterne.append(n)
		for i in 5:  # wer hier wohnt, schläft tief
			var a := modell(EGLB, "KitzLiegt", Vector3.ZERO, i * 1.7) if i < 3 else fremd("tierhof", "KapiGanz")
			a.global_position = sp.auf(sp.lang() * (0.15 + 0.17 * i), 1.9 if i % 2 else -1.9)
			if i >= 3:
				a.scale = Vector3(1, 0.62, 1)
				a.rotation.y = i * 1.2
			schlafen.append([a, a.scale])
		stimme = AudioStreamPlayer.new()
		stimme.volume_db = 11.0
		node.add_child(stimme)
		if not headless:
			AudioServer.set_bus_volume_db(0, AudioServer.get_bus_volume_db(0) - 15.0)

	func weg_damit() -> void:
		if not headless:
			main._apply_settings()

	func _ton(i: int) -> void:
		if headless:
			return
		var n: int = LIED[i]
		if not toene.has(n):
			var k = load("res://klang.gd")
			toene[n] = main._wav(k.chime(22050, [440.0 * pow(2.0, (n - 69) / 12.0)], 0.05, 1.6, 0.3), 22050)
		stimme.stream = toene[n]
		stimme.play()

	func nah(delta: float) -> void:
		var lp = main.local_player
		var r := node.global_basis
		for i in N:
			var n: Node3D = sterne[i]
			var u := clampf((sp.t - _landet(i) + 8.0) / 8.0, 0.0, 1.0)
			var unten := _wo(i) + Vector3(sin(uhr * 0.7 + i) * 2.0 * (1.0 - u), 0.55 + 42.0 * (1.0 - u) + 0.1 * sin(uhr * 1.6 + i), 0)
			var oben: float = n.get_meta("oben")
			var geholt: bool = int(st()[0]) >> i & 1
			if geholt and oben < 1.0:
				oben = minf(1.0, oben + delta / 2.6)
				n.set_meta("oben", oben)
			var b: Vector2 = BILD[i]
			var himmel := node.global_position + r.x * b.x * 1.7 + Vector3(0, 44.0, 0) + r.z * (b.y - 13.0) * 1.7  # über der Lichtung am Ort
			var e := oben * oben * (3.0 - 2.0 * oben)
			n.global_position = unten.lerp(himmel, e) + Vector3(0, sin(oben * PI) * 6.0, 0)
			n.rotation.y = uhr * (1.4 if oben < 1.0 else 0.0) + i
			n.rotation.x = -PI * 0.5 * e
			if oben >= 1.0:
				n.rotation.y = 0.0
			n.scale = Vector3.ONE * lerpf(1.0, 5.0 + 0.5 * sin(uhr * 2.0 + i), e)
			n.get_child(1).visible = not geholt and u >= 1.0
			if lp and not geholt and u >= 1.0 and main._flat(lp.global_position).distance_to(main._flat(unten)) < 1.7 and Engine.get_process_frames() % 12 == 0:
				will("stern", i)
		for a in schlafen:
			a[0].scale = a[1] * Vector3(1, 1.0 + 0.04 * sin(uhr * 1.5 + a[0].position.x), 1)
		if spiel_t >= 0.0:  # alle da: das ganze Lied, leise, wie eine Spieluhr
			spiel_t -= delta
			if spiel_t < 0.0 and spiel_i < N:
				_ton(spiel_i)
				spiel_t = DAUERN[spiel_i] * 0.42
				spiel_i += 1

	func bitte(s: int, was: String, i: int) -> void:
		if was != "stern" or i < 0 or i >= N or int(st()[0]) >> i & 1 or sp.t < _landet(i) or not bei(s, _wo(i) + Vector3(0, 0.5, 0), 5.0):
			return
		st()[0] = int(st()[0]) | 1 << i
		st()[1] = int(st()[1]) + 1
		sende()
		alle("stern", [i, st()[1]])
		if int(st()[1]) >= N:
			geschafft()

	func fx(_was: String, dat: Array) -> void:
		_ton(int(dat[1]) - 1)
		main.chips(_wo(dat[0]) + Vector3(0, 0.6, 0), Color(1.0, 0.88, 0.5), 14)
		if dat[1] == N:
			spiel_t = 2.6
			sagen("Schau nach oben!", Vector3(0, 2.6, 0), 7.0)
			spiel_i = 0

	func ziel() -> Array:
		if sp.t < _landet(0):
			return ["Pssst. Schau in den Himmel.", mitte()]
		var lp: Vector3 = main.local_player.global_position
		var best := mitte()
		var weit := 1e9
		for i in N:
			if not int(st()[0]) >> i & 1 and sp.t >= _landet(i) and lp.distance_to(_wo(i)) < weit:
				best = _wo(i)
				weit = lp.distance_to(best)
		return [tr("Sammelt die gefallenen Sterne ein: %d von %d." % [st()[1], N]), best]
