extends RefCounted
## Update 165, verzauberte Momente: ein Tag als Affe, winzig klein, alles aus Holz. (grossmomente.gd plant und verwandelt, grossmoment.gd Grundklasse)
const Figuren := preload("res://figuren.gd")


## Auf dem Affen-Altar schwebt eine Zauberbanane. Wer abbeißt, ist ein Affe, klettert auf Bäume und holt Bananen aus den Kronen.
class Affe extends "res://grossmoment.gd":
	const ZIEL := 10
	const WINKEN := ["Uh uh! Beiß ab!", "Ah ah! Komm, sei ein Affe!", "Uh! Da oben hängen Bananen!"]
	var banane: Node3D
	var freunde: Array = []
	var bund: Array = []
	var ruf := 2.0
	var froh := 0.0

	## [Bananen [Baum, Winkel, Höhe], geholt (Bits), Anzahl]
	func anfang() -> Array:
		var liste: Array = main._trees_near(mitte(), 40.0).filter(func(i): return main.tree_pos(i).distance_to(mitte()) > 6.5 and main.tree_h(i) > 6.0 and i != main.stur.baum)
		liste.shuffle()
		var aus := []
		for i in liste:
			if aus.size() < 16 and not aus.any(func(b): return main.tree_pos(b[0]).distance_to(main.tree_pos(i)) < 4.0):
				var v: Vector3 = mitte() - main.tree_pos(i)
				aus.append([i, atan2(v.z, v.x) + randf_range(-0.9, 0.9), randf_range(3.0, clampf(main.tree_h(i) * 0.45, 3.4, 6.6))])
		return [aus, 0, 0]

	func noetig() -> int:
		return clampi(st()[0].size() - 3, 1, ZIEL) if not st().is_empty() else ZIEL

	func bund_ort(i: int) -> Vector3:
		var b: Array = st()[0][i]
		var r: float = main.tree_r(b[0]) * 0.86 + 0.34
		var h: float = b[2] if main.t_state[b[0]] == 0 else 0.7  # jemand hat den Baum gefällt: sie liegt unten
		return main.tree_pos(b[0]) + Vector3(cos(b[1]) * r, h, sin(b[1]) * r)

	func bauen() -> void:
		teil("AffenAltar")
		rohr(1.25, 0.8, Vector3.ZERO)
		banane = teil("ZauberBanane", Vector3(0, 1.75, 0))
		for x in [-1.0, 1.0]:
			var f: Dictionary = Figuren.bauen(main, node, "affe", Vector3(2.5 * x, 0, -0.6), 0.5 * x)
			freunde.append(f)
		if st().is_empty():
			return
		for i in st()[0].size():
			var n := teil("BananenBund")
			n.top_level = true
			n.visibility_range_end = 90.0
			n.global_position = bund_ort(i)
			bund.append(n)
			wachsen(n, 1.0, 0.6, 0.1 * i)
		zeigen()

	func zeigen() -> void:
		for i in bund.size():
			bund[i].visible = not (int(st()[1]) >> i & 1)

	func nah(delta: float) -> void:
		banane.position.y = 1.8 + 0.12 * sin(uhr * 1.8)
		banane.rotation.y = uhr * 0.9
		froh = maxf(0.0, froh - delta)
		for i in 2:
			var f: Dictionary = freunde[i]
			var s := sin(uhr * 7.0 + i * PI)
			f.k.position.y = absf(s) * (0.35 if froh > 0.0 else 0.1)
			f.arm_l.rotation = Vector3(2.6 + s * 0.35, 0, -0.4)
			f.arm_r.rotation = Vector3((2.6 if froh > 0.0 else 1.2) - s * 0.35, 0, 0.4)
			f.kopf.rotation.y = 0.3 * sin(uhr * 1.3 + i)
		ruf -= delta
		if ruf <= 0.0 and nah_genug(45.0):
			ruf = 9.0
			sagen(WINKEN[int(uhr) % 3], Vector3(-2.5, 2.4, -0.6), 3.0)
			ton("kicher", mitte(), -3.0, 1.3)
		var lp = main.local_player
		if lp == null:
			return
		for i in bund.size():
			if bund[i].visible:
				bund[i].global_position = bund_ort(i)
				bund[i].rotation.y = 0.2 * sin(uhr * 1.4 + i)
				if Engine.get_process_frames() % 10 == 0 and sp.form(lp.peer_id) == "affe" and (lp.global_position + Vector3(0, 0.8, 0)).distance_to(bund_ort(i)) < 1.75:
					will("banane", i)

	func bitte(s: int, was: String, i: int) -> void:
		if was != "banane" or sp.form(s) != "affe" or i < 0 or i >= st()[0].size() or int(st()[1]) >> i & 1 or not bei(s, bund_ort(i), 4.0):
			return
		st()[1] = int(st()[1]) | 1 << i
		st()[2] = int(st()[2]) + 1
		sende()
		zeigen()
		alle("banane", [i])
		if int(st()[2]) == noetig():
			alle("froh")
			geschafft()

	func fx(was: String, dat: Array) -> void:
		if was == "froh":
			froh = 12.0
			main.confetti_at(mitte() + Vector3(0, 3, 0))
			return
		var o := bund_ort(dat[0])
		main.chips(o, Color(1.0, 0.86, 0.25), 16)
		ton("biss", o, 0.0, 1.1)
		ton("pling", o, 0.0, 1.0 + 0.05 * int(st()[2]))

	func target() -> Array:
		return ["form"] if schaut(mitte() + Vector3(0, 1.6, 0), 4.6, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Wieder Mensch werden" if sp.form(main._my_id()) != "" else "[E] Von der Zauberbanane abbeißen"

	func use(_t: Array) -> void:
		will("form", 0 if sp.form(main._my_id()) != "" else 1)

	func ziel() -> Array:
		if sp.form(main._my_id()) == "":
			return ["Beiß von der Zauberbanane ab. Dann bist du ein Affe!", mitte()]
		var best := mitte()
		var weit := 1e9
		for i in bund.size():
			var w: float = main.local_player.global_position.distance_to(bund_ort(i))
			if bund[i].visible and w < weit:
				weit = w
				best = bund_ort(i)
		return [tr("Klettere auf die Bäume und hol Bananen: %d von %d." % [st()[2], noetig()]), best]


## Ein Wunderpilz macht winzig. Im Moos liegt ein kleines Land: Ameisen, Eichelhäuser, ein hohler Ast. Sie brauchen Hilfe mit den Krümeln.
class Winzig extends "res://grossmoment.gd":
	const KRUEMEL := [Vector3(-2.55, 0.03, -1.5), Vector3(2.55, 0.5, -0.12), Vector3(3.05, 0.02, 2.1), Vector3(-0.9, 0.02, -2.9), Vector3(1.0, 0.02, 3.0), Vector3(-3.25, 0.02, 0.5)]
	const BAU := Vector3(-1.5, 0, 2.35)
	const LOCH := Vector3(-1.05, 0.1, 1.1)
	const AMEISEN := 16
	var pilz: Node3D
	var kruemel: Array = []
	var ameisen: Array = []
	var koenigin: Node3D
	var ruf := 1.0
	var tanz := 0.0

	## [im Bau (Bits), Anzahl, {Spieler: Krümel}]
	func anfang() -> Array:
		return [0, 0, {}]

	func bauen() -> void:
		teil("MiniRand")
		pilz = teil("WunderPilz")
		rohr(0.32, 1.2, Vector3.ZERO)
		rohr(0.95, 0.5, Vector3(0, 1.25, 0))
		fest2(EGLB, "AmeisenBau", BAU, 2.8, 0.42)
		fest2(MGLB, "HohlAst", Vector3(-2.55, 0, -1.5), 0.5)
		fest2(MGLB, "PilzTreppe", Vector3(2.0, 0, 0.75), 0.0)
		var keks := fest2(MGLB, "Keks", Vector3(1.55, 0.0, -2.35), 0.8)
		keks.position.y = 0.01
		for h in [[Vector3(2.6, 0, 1.9), 2.2, 1.0], [Vector3(3.15, 0, 1.35), 1.6, 0.8], [Vector3(-3.0, 0, 1.1), -2.0, 0.9], [Vector3(0.35, 0, 3.35), 3.1, 1.0]]:
			fest2(MGLB, "EichelHaus", h[0], h[1], h[2])
		koenigin = modell(EGLB, "AmeisenKoenigin", LOCH + Vector3(-0.12, 0.02, 0.28), 0.35)
		koenigin.scale = Vector3.ONE * 0.38
		for i in KRUEMEL.size():
			var k := teil("Kruemel", KRUEMEL[i])
			kruemel.append(k)
		for i in AMEISEN:
			var a := modell(EGLB, "AmeiseBlatt")
			a.scale = Vector3.ONE * 0.3
			ameisen.append(a)
		zeigen()

	func form_weg(s: int) -> void:
		if st()[2].has(s):
			st()[2].erase(s)

	## Ameisenstraße: Keks -> um den Pilz -> Bau und zurück
	func _strasse(u: float) -> Vector3:
		var p := [Vector3(1.35, 0, -1.85), Vector3(0.9, 0, -1.0), Vector3(0.75, 0, 0.2), Vector3(0.2, 0, 1.0), LOCH * Vector3(1, 0, 1) + Vector3(0.1, 0, 0.05)]
		var f := clampf(u, 0.0, 0.9999) * (p.size() - 1)
		var i := int(f)
		return (p[i] as Vector3).cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], f - i)

	func zeigen() -> void:
		for i in kruemel.size():
			kruemel[i].visible = not (int(st()[0]) >> i & 1)

	func nah(delta: float) -> void:
		tanz = maxf(0.0, tanz - delta)
		pilz.scale = Vector3(1.0 + 0.015 * sin(uhr * 2.0), 1.0 - 0.02 * sin(uhr * 2.0), 1.0 + 0.015 * sin(uhr * 2.0))
		koenigin.position.y = 0.12 + (0.14 * absf(sin(uhr * 7.0)) if tanz > 0.0 else 0.0)
		for i in AMEISEN:
			var u := fmod(uhr * 0.07 + float(i) / AMEISEN, 1.0)
			var hin := u < 0.5
			var f := u * 2.0 if hin else 2.0 - u * 2.0
			var p := _strasse(f)
			var v := _strasse(f + 0.02) - _strasse(f - 0.02)
			var quer := Vector3(-v.z, 0, v.x).normalized() * (0.09 if hin else -0.09) * (1.0 if hin else -1.0)
			ameisen[i].position = p + quer + Vector3(0, 0.08 * absf(sin(uhr * 8.0 + i)) if tanz > 0.0 else 0.0, 0)
			ameisen[i].rotation.y = blick_ry(v if hin else -v)
		var wer: Dictionary = st()[2]
		for i in kruemel.size():
			var tr_: Node3D = null
			for s in wer:
				if wer[s] == i:
					tr_ = main._player(s)
			var hin_: Vector3 = tr_.global_position + Vector3(0, 0.42, 0) if tr_ else welt(KRUEMEL[i]) + Vector3(0, 0.015 * absf(sin(uhr * 2.4 + i)), 0)
			kruemel[i].global_position = kruemel[i].global_position.lerp(hin_, minf(1.0, delta * 18.0)) if uhr > 0.2 and kruemel[i].global_position.distance_to(hin_) < 3.0 else hin_
		ruf -= delta
		if ruf <= 0.0 and nah_genug(30.0):
			ruf = 11.0
			sagen("Hilfe! Der Keks ist zerbröselt!", BAU + Vector3(0.2, 1.35, -0.4), 4.0)
			ton("kicher", welt(BAU), -8.0, 2.6)
		var lp = main.local_player
		if lp == null or sp.form(lp.peer_id) != "winzig" or Engine.get_process_frames() % 10 != 0:
			return
		var o := hier(lp.global_position)
		if wer.has(lp.peer_id):
			if o.distance_to(LOCH) < 0.75:
				will("gib")
		else:
			for i in kruemel.size():
				if kruemel[i].visible and not i in wer.values() and o.distance_to(KRUEMEL[i]) < 0.36:
					will("nimm", i)
					break

	func bitte(s: int, was: String, i: int) -> void:
		var z := st()
		if sp.form(s) != "winzig":
			return
		if was == "nimm" and i >= 0 and i < KRUEMEL.size() and not int(z[0]) >> i & 1 and not i in z[2].values() and not z[2].has(s) and bei(s, welt(KRUEMEL[i]), 1.2):
			z[2][s] = i
			sende()
			alle("nimm", [i])
		elif was == "gib" and z[2].has(s) and bei(s, welt(LOCH), 1.6):
			z[0] = int(z[0]) | 1 << int(z[2][s])
			z[1] = int(z[1]) + 1
			z[2].erase(s)
			sende()
			zeigen()
			alle("gib", [z[1]])
			if int(z[1]) >= KRUEMEL.size():
				geschafft()

	func lauf(_delta: float) -> void:
		if multiplayer.is_server() and not st().is_empty():
			for s in st()[2].keys():
				if main._player(s) == null:
					st()[2].erase(s)

	func fx(was: String, dat: Array) -> void:
		if was == "nimm":
			ton("pop", mitte(), -4.0, 1.8)
			return
		tanz = 12.0 if dat[0] == KRUEMEL.size() else 1.6
		ton("pling", welt(LOCH), 0.0, 1.0 + 0.1 * int(dat[0]))
		funken(LOCH + Vector3(0, 0.2, 0), Color(1.0, 0.85, 0.5), 10)
		if dat[0] == KRUEMEL.size():
			sagen("Danke, großer kleiner Holzfäller!", BAU + Vector3(0.2, 1.35, -0.4), 6.0)
			main.confetti_at(welt(Vector3(0, 2.2, 0)))

	func target() -> Array:
		var klein: bool = sp.form(main._my_id()) != ""
		return ["form"] if schaut(mitte() + Vector3(0, 0.25 if klein else 1.3, 0), 1.0 if klein else 3.8, 0.4 if klein else 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Wieder groß werden" if sp.form(main._my_id()) != "" else "[E] Vom Wunderpilz abbeißen"

	func use(_t: Array) -> void:
		will("form", 0 if sp.form(main._my_id()) != "" else 1)

	func ziel() -> Array:
		var ich_: int = main._my_id()
		if sp.form(ich_) == "":
			return ["Beiß vom Wunderpilz ab. Dann bist du winzig!", mitte()]
		if st()[2].has(ich_):
			return ["Bring den Krümel zum Ameisenbau.", welt(LOCH)]
		for i in KRUEMEL.size():
			if not int(st()[0]) >> i & 1 and not i in st()[2].values():
				return [tr("Such die Krümel für die Ameisen: %d von %d." % [st()[1], KRUEMEL.size()]), welt(KRUEMEL[i])]
		return ["", mitte()]


## Eine Welle läuft durch den Wald, und alles ist geschnitzt: Bäume, Gras, Affen und du. Sechs Blumen sind noch bunt und holen die Farbe zurück.
class Holz extends "res://grossmoment.gd":
	const N := 6
	const WEIT := 210.0
	var blumen: Array = []
	var stoffe: Array = []
	var stoff: StandardMaterial3D
	var figuren: Array = []   # [Modell, altes Material]
	var rein_ := -1.0

	## [gefunden (Bits), Anzahl]
	func anfang() -> Array:
		return [0, 0]

	func _wo(i: int) -> Vector3:
		return sp.auf(lerpf(3.0, sp.lang() - 3.0, (i + 0.5) / N), 1.55 * (1.0 if (i + int(sp.akt.saat)) % 2 else -1.0))

	func bauen() -> void:
		for i in N:
			var b := teil("FarbBlume")
			b.global_position = _wo(i)
			b.rotation.y = i * 1.1
			wachsen(b, 1.25, 0.8, 2.0)
			b.visibility_range_end = 160.0
			blumen.append(b)
		stoffe = [main.leaf_shader, main.bark_shader, main.zonen.blick_stoff, main.zonen.kaefer_stoff, main.unterholz.stoff, main.boden_mat]
		stoff = StandardMaterial3D.new()
		stoff.albedo_texture = load("res://textures/mix_holz_glatt.png")
		stoff.albedo_color = Color(0.86, 0.6, 0.36)
		stoff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		stoff.uv1_triplanar = true
		stoff.uv1_scale = Vector3.ONE * 1.4
		stoff.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		stoff.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		zeigen()

	func _setzen(r: float, k: float) -> void:
		for m in stoffe:
			if m:
				m.set_shader_parameter("holzwelt", Vector4(sp.akt.p.x, sp.akt.p.z, r, k))

	func weg_damit() -> void:
		_setzen(0.0, 0.0)
		_figuren(false)

	## Affen und Spieler werden geschnitzte Figuren
	func _figuren(an: bool) -> void:
		if an and figuren.is_empty() and not headless:
			var alle_: Array = main.players_node.get_children().map(func(p): return p.model)
			alle_.append_array(main.monkeys.map(func(m): return m.vis).filter(func(v): return is_instance_valid(v) and v.is_inside_tree() and v.global_position.distance_to(mitte()) < 120.0))
			for w in alle_:
				for mi in w.find_children("*", "MeshInstance3D", true, false):
					if not mi in main.local_player.back_logs:
						figuren.append([mi, mi.material_override])
						mi.material_override = stoff
		elif not an:
			for f in figuren:
				if is_instance_valid(f[0]) and f[0].material_override == stoff:
					f[0].material_override = f[1]
			figuren = []

	func staerke() -> float:
		return 1.0 - 0.6 * float(st()[1]) / N if sp.fertig_t < 0.0 and int(st()[1]) < N else 0.0

	func nah(delta: float) -> void:
		var e: float = float(sp.akt.dauer) - sp.t
		rein_ = staerke() if rein_ < 0.0 else move_toward(rein_, staerke(), delta * 0.35)
		var r: float = WEIT * smoothstep(2.0, 11.0, sp.t) * smoothstep(0.0, 6.0, e)
		_setzen(r, rein_)
		var an: bool = sp.t > 5.0 and e > 3.0 and rein_ > 0.3
		if an != not figuren.is_empty():
			_figuren(an)
			if an and nah_genug(80.0) and sp.t < 12.0:
				ton("creak", main.local_player.global_position, 3.0, 0.7)
				ton("holzblock", main.local_player.global_position, 2.0, 0.6)
		for i in N:
			if blumen[i].visible:
				blumen[i].rotation.z = 0.08 * sin(uhr * 1.7 + i)

	func zeigen() -> void:
		for i in blumen.size():
			blumen[i].visible = not (int(st()[0]) >> i & 1)

	func bitte(s: int, was: String, i: int) -> void:
		if was != "blume" or i < 0 or i >= N or int(st()[0]) >> i & 1 or not bei(s, _wo(i) + Vector3(0, 1, 0), 6.0):
			return
		st()[0] = int(st()[0]) | 1 << i
		st()[1] = int(st()[1]) + 1
		sende()
		zeigen()
		alle("blume", [i, st()[1]])
		if int(st()[1]) >= N:
			geschafft()

	func fx(_was: String, dat: Array) -> void:
		var o := _wo(dat[0]) + Vector3(0, 1.4, 0)
		for c in [Color(0.9, 0.25, 0.2), Color(1, 0.85, 0.25), Color(0.3, 0.75, 0.35), Color(0.3, 0.55, 0.95), Color(0.75, 0.45, 0.95)]:
			main.chips(o, c, 9)
		ton("funkeln", o, 0.0, 0.9 + 0.06 * int(dat[1]))

	func target() -> Array:
		for i in blumen.size():
			if blumen[i].visible and schaut(_wo(i) + Vector3(0, 1.1, 0), 4.6, 0.6):
				return ["blume", i]
		return []

	func prompt(_t: Array) -> String:
		return "[E] Farbe freilassen"

	func use(z: Array) -> void:
		will("blume", z[1])

	func ziel() -> Array:
		var best := mitte()
		var weit := 1e9
		for i in N:
			var w: float = main.local_player.global_position.distance_to(_wo(i))
			if not int(st()[0]) >> i & 1 and w < weit:
				weit = w
				best = _wo(i)
		return [tr("Such die bunten Blumen, dann kommt die Farbe zurück: %d von %d." % [st()[1], N]), best]
