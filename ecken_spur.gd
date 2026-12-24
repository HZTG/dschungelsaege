extends RefCounted
## Update 160, Orte mit Spuren: vergrabener Schatz, altes Holzfäller-Lager mit Brief, Fußspuren vom Unbekannten, Ende vom Regenbogen.


## Dreimal graben, dann kommt eine Truhe hoch. Obenauf liegt immer erst ein frecher Zettel.
class Schatz extends "res://ecke.gd":
	const ZETTEL := ["Auf dem Zettel steht: War schon da. Ätsch! Dein Affe", "Auf dem Zettel steht: Mein Pausenbrot. Nicht anfassen! Opa", "Auf dem Zettel steht: Glückwunsch! Du hast ein Loch gegraben.", "Auf dem Zettel steht: Hier war mal ein größerer Schatz."]
	var haufen: Node3D
	var truhe: Node3D
	var deckel: Node3D
	var schaufel: Node3D
	var brief: Node3D
	var box: CollisionShape3D
	var hoch := 0.0
	var schwung := 0.0

	func bauen() -> void:
		teil("SchatzPlatz")
		haufen = teil("SchatzHaufen")
		truhe = gelenk(Vector3.ZERO)
		teil("Truhe", Vector3.ZERO, 0.0, truhe)
		deckel = teil("TruheDeckel", Vector3(0, 0.66, 0.4), 0.0, truhe)
		brief = teil("Brief", Vector3(0, 0.8, 0), 0.4, truhe)
		schaufel = teil("Schaufel", Vector3(1.75, 0.0, 0.4))
		schaufel.rotation.z = -0.2
		box = kiste(Vector3(1.4, 1.0, 0.9), Vector3(0, 0.5, 0))
		hoch = 1.0 if x() >= 3 else 0.0

	func zeigen() -> void:
		box.disabled = x() < 3
		brief.visible = x() < 4

	func nah(delta: float) -> void:
		var n := x()
		hoch = move_toward(hoch, 1.0 if n >= 3 else 0.0, delta * 0.7)
		var k := smoothstep(0.0, 0.6, hoch)
		haufen.scale = haufen.scale.lerp(Vector3(1.0 + 0.1 * n, maxf(0.12, 1.0 - 0.3 * n), 1.0 + 0.1 * n), minf(1.0, delta * 6.0))
		truhe.position.y = lerpf(-1.25, 0.05, k)
		truhe.visible = n >= 3
		deckel.rotation.x = 1.9 * smoothstep(0.6, 1.0, hoch)
		schwung = maxf(0.0, schwung - delta * 1.8)
		var s := sin(schwung * PI)
		schaufel.position = Vector3(1.75, 0, 0.4).lerp(Vector3(0.7, 0.15 + 0.6 * s, 0), s)
		schaufel.rotation.z = -0.2 + 1.1 * s

	func bitte(s: int, was: String, _i: int) -> void:
		if not bei(s, mitte(), 5.0):
			return
		if was == "grab" and x() < 3:
			alle("grab", [x() + 1])
			merke(x() + 1)
		elif was == "zettel" and x() == 3:
			alle("zettel")
			merke(4)
			sp.fertig(z, s, 2.2)

	func fx(was: String, d: Array) -> void:
		if was == "grab":
			schwung = 1.0
			ton("chop", mitte(), -2.0, 0.6)
			for i in 3:
				funken(Vector3(-0.5 + i * 0.5, 0.4, 0), Color(0.5, 0.35, 0.22), 18)
			if int(d[0]) >= 3:
				ton("tuer", mitte(), -4.0, 1.1)
		else:
			sagen(ZETTEL[nr % ZETTEL.size()], Vector3(0, 2.6, 0), 5.0)
			spaeter(2.0, func():
				ton("geldregen", mitte(), 6.0)
				for i in 4:
					funken(Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.25), 20))

	func target() -> Array:
		if x() >= 4 or not schaut(welt(Vector3(0, 0.5, 0)), 3.4, 0.68):
			return []
		return ["grab"] if x() < 3 else ["zettel"]

	func prompt(t: Array) -> String:
		return "[E] Graben" if t[0] == "grab" else "[E] Zettel lesen"

	func use(t: Array) -> void:
		will(t[0])


## Verlassenes Lager: ein Brief mit einem Stück Geschichte, ein Feuer, das von selbst angeht, und ein Stamm zum Schälen.
class Lager extends "res://ecke.gd":
	const BRIEFE := [
		["Der verlorene Hut", "Lieber Finder,\n\nich heiße Karl. Heute hat mir der Wind den Hut geklaut. Ich bin hinterhergerannt. Der Hut ist schneller.\n\nIch lasse mein Zelt hier stehen. Ein Mann ohne Hut braucht kein Zelt.\n\nKarl, ohne Hut"],
		["Der Hut ist gesehen worden", "Lieber Finder,\n\nein Affe trägt jetzt meinen Hut. Er steht ihm leider besser als mir.\n\nIch habe ihm drei Bananen angeboten. Er hat die Bananen genommen. Und den Hut behalten.\n\nKarl, immer noch ohne Hut"],
		["Ein Tausch", "Lieber Finder,\n\nder Affe wollte meine Stiefel gegen den Hut tauschen. Ich habe Ja gesagt.\n\nJetzt hat er Hut und Stiefel. Ich glaube, ich habe das Spiel nicht verstanden.\n\nKarl, barfuß"],
		["Der Riese", "Lieber Finder,\n\nich habe ganz große Fußspuren gesehen. Sie waren so lang wie meine Säge.\n\nIch bin nicht weggelaufen. Ich bin nur sehr schnell woanders hingegangen.\n\nKarl, schnell"],
		["Gute Nachricht", "Lieber Finder,\n\nder Affe hat mir den Hut zurückgebracht. Es lag eine Nuss darin.\n\nIch glaube, wir sind jetzt Freunde. Den Hut tragen wir abwechselnd. Montags er, dienstags ich.\n\nKarl, dienstags mit Hut"],
		["Zuhause", "Lieber Finder,\n\nwenn du das liest, sitze ich mit dem Affen am Meer. Er hat das Zelt aufgebaut. Ich habe es umgeworfen. Wir lachen viel.\n\nPass gut auf den Wald auf.\n\nKarl und der Affe"],
	]
	const BRIEF := Vector3(0.3, 0.57, -1.95)
	const BOCK := Vector3(4.2, 0, -1.7)
	const BAHNEN := 6
	var rinden: Array = []
	var locken: Array = []
	var flamme: CPUParticles3D
	var glut: OmniLight3D
	var an_t := 0.0
	var fall := {}           # Bahn -> Zeit

	func bauen() -> void:
		teil("Lager")
		kiste(Vector3(3.4, 2.0, 2.0), Vector3(-2.4, 0.9, 2.4), null, Vector3(0, PI * 0.25, 0))
		kiste(Vector3(1.9, 0.5, 0.5), Vector3(0.65, 0.25, -1.95))
		kiste(Vector3(0.5, 0.48, 1.7), Vector3(2.2, 0.24, -0.75))
		kiste(Vector3(1.4, 1.1, 1.7), Vector3(2.0, 0.55, 3.8))
		rohr(0.46, 0.6, Vector3(-2.4, 0, -2.6))
		teil("Brief", BRIEF, 0.3)
		var b := gelenk(BOCK)
		b.rotation.y = PI * 0.5
		teil("SchaelBock", Vector3.ZERO, 0.0, b)
		kiste(Vector3(4.2, 1.35, 0.8), Vector3(0, 0.67, 0), b)
		teil("Eisen", BOCK + Vector3(-0.9, 0, -1.9))
		rinden = []
		locken = []
		for i in BAHNEN:
			var r := teil("Rinde", Vector3(0, 0.95, 0), 0.0, b)
			r.rotation.x = (i + 0.5) * TAU / BAHNEN
			rinden.append(r)
			var l := teil("Locke", Vector3(-1.7 + 0.65 * i, 0, (-0.85 if i % 2 == 0 else 0.85)), i * 0.8, b)
			locken.append(l)
		flamme = staub(Vector3(0.3, 0.3, -0.6), Color(1.0, 0.55, 0.15), 22, 0.7, Vector3(0, 1.4, 0), 0.25, 0.16, -0.6)
		flamme.emitting = false
		glut = licht(Vector3(0.3, 1.0, -0.6), Color(1.0, 0.65, 0.3), 8.0, 0.0, true)

	## x = Tag * 10 + geschälte Bahnen
	func heute_nr() -> int:
		return int(Time.get_unix_time_from_system() / 86400.0) % 100000

	func geschaelt() -> int:
		return x() % 10 if x() / 10 == int(main.prog.get("eck", {}).get("tag", 0)) else 0

	func nah(delta: float) -> void:
		an_t = maxf(0.0, an_t - delta)
		an(flamme, an_t > 0.0)
		glut.light_energy = (1.6 + 0.3 * sin(uhr * 13.0)) if an_t > 0.0 else 0.0
		var n := geschaelt()
		for i in BAHNEN:
			if i < n and fall.has(i) and fall[i] < 1.0:
				fall[i] = minf(1.0, fall[i] + delta * 1.3)
				rinden[i].scale = Vector3(1.0 - fall[i], 1.0 + fall[i], 1.0 + fall[i])  # rollt sich vom Ende her auf
			rinden[i].visible = i >= n or (fall.has(i) and fall[i] < 1.0)
			if i >= n:
				rinden[i].scale = Vector3.ONE
			locken[i].visible = i < n and not rinden[i].visible

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "brief" and bei(s, welt(BRIEF), 5.0):
			alle("brief")
			sp.fertig(z, s, 1.0)
		elif was == "schael" and bei(s, welt(BOCK), 5.0):
			var tag := heute_nr()
			if int(sp.daten().get("tag", 0)) != tag:
				sp.daten()["tag"] = tag
			var n := geschaelt()
			if n >= BAHNEN:
				return
			var m: float = sp.SCHAELEN * main.zone_value(int(main.unlocked_zone)) * main.mill_mult()
			print("MP ecken_spur.gd:162 ", main.money)
			main.money += m
			main._send_team(0, "")
			merke(tag * 10 + n + 1)
			alle("schael", [n, main.fmt(m)])

	func fx(was: String, d: Array) -> void:
		if was == "brief":
			an_t = 45.0
			ton("dampf", welt(Vector3(0.3, 0.3, -0.6)), 2.0, 1.2)
			ton("schelle", welt(Vector3(0.3, 1.0, -0.6)), -4.0, 0.7)
			funken(Vector3(0.3, 0.5, -0.6), Color(1.0, 0.6, 0.2), 20)
			return
		fall[int(d[0])] = 0.0
		ton("raschel", welt(BOCK), 2.0, 0.7)
		ton("coin", welt(BOCK), -8.0)
		for i in 3:
			funken(BOCK + Vector3(0, 1.3, -1.4 + i * 1.4), Color(0.88, 0.7, 0.42), 10)
		if not headless and main.local_player and ich().length() < 14.0:
			main.float_text(welt(BOCK + Vector3(0, 2.0, 0)), "+%s Geld" % d[1], Color(1, 0.88, 0.4), 40)

	func target() -> Array:
		if schaut(welt(BRIEF), 3.2, 0.78):
			return ["brief"]
		return ["schael"] if geschaelt() < BAHNEN and schaut(welt(BOCK + Vector3(0, 1.0, 0)), 3.8, 0.66) else []

	func prompt(t: Array) -> String:
		return "[E] Den Brief lesen" if t[0] == "brief" else "[E] Rinde abziehen"

	func use(t: Array) -> void:
		will(t[0])
		if t[0] == "brief":
			sp.brief = BRIEFE[nr % BRIEFE.size()]
			main.open_overlay("eckbrief")


## Riesige Fußspuren laufen durch vier Zonen am Waldweg entlang. Am Ende liegt ein Lager für jemanden, der sehr groß ist.
class Unbekannt extends "res://ecke.gd":
	const WORTE := ["Die sind mir zu klein.", "Behalt ruhig die Socken."]
	const STIEFEL := Vector3(-1.6, 1.0, -1.2)
	var augen: Node3D
	var guckt := 0.0
	var kuehn := 0.0
	var spuren: Array = []

	func bauen() -> void:
		teil("RiesenLager")
		rohr(0.75, 2.2, Vector3(-2.7, 0, -0.5))
		rohr(0.75, 2.2, Vector3(-0.6, 0, -1.3))
		rohr(1.1, 1.4, Vector3(2.8, 0, -0.6))
		augen = teil("RiesenAugen", Vector3(0, 0.4, 4.7))

	## die Spuren stehen immer (sie sind der Weg hierher), kleine Stücke mit kurzer Sichtweite
	func spuren_legen() -> void:
		if headless:
			return
		var o: Dictionary = sp.ort(z)
		var zo := zone()
		var q: float = float(main.ZR[maxi(0, zo - 4)]) + 5.0
		var ende: float = main._dist_c(o.weg)
		var alle_: Array = []
		var i := 0
		while q < ende:
			var a: float = main.trail_angle(o.k, main._eucl_c(main._at_q(main.trail_angle(o.k, q), q)))
			var p: Vector3 = main._at_q(a, q)
			var a2: float = main.trail_angle(o.k, main._eucl_c(main._at_q(main.trail_angle(o.k, q + 1.0), q + 1.0)))
			var v: Vector3 = main._flat(main._at_q(a2, q + 1.0) - p).normalized()
			var s := 0.55 if i % 2 == 0 else -0.55
			alle_.append(Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)), p + Vector3(-v.z, 0, v.x) * s + Vector3(0, 0.03, 0)))
			i += 1
			q += 1.9
		for k in 5:  # abbiegen zum Lager
			var p2: Vector3 = o.weg.lerp(o.p, 0.15 + 0.13 * k)
			var v2: Vector3 = main._flat(o.p - o.weg).normalized()
			alle_.append(Transform3D(Basis(Vector3.UP, atan2(-v2.x, -v2.z)), p2 + Vector3(-v2.z, 0, v2.x) * (0.55 if k % 2 == 0 else -0.55) + Vector3(0, 0.03, 0)))
		for b in range(0, alle_.size(), 14):
			var teil_ := alle_.slice(b, b + 14)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = main.glb_mesh(EGLB, "Abdruck")
			mm.instance_count = teil_.size()
			var m0: Vector3 = teil_[teil_.size() / 2].origin
			for j in teil_.size():
				mm.set_instance_transform(j, Transform3D(teil_[j].basis, teil_[j].origin - m0))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = main.zonen.blick_stoff
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 85.0
			mi.position = m0
			sp.add_child(mi)
			spuren.append(mi)

	func weg_damit() -> void:
		for s in spuren:
			s.queue_free()
		spuren = []

	func nah(delta: float) -> void:
		var l := ich()
		kuehn = maxf(0.0, kuehn - delta)
		# schaut man genau hin, taucht er ab. Schaut man weg, guckt er wieder
		var hin: bool = l.length() < 14.0 and main.interact.blick(welt(Vector3(0, 2.2, 4.7)), self) > 0.94
		guckt = move_toward(guckt, 1.0 if kuehn > 0.0 or (l.length() < 26.0 and not hin) else 0.0, delta * (4.0 if hin else 1.2))
		augen.position.y = 0.3 + 2.2 * guckt + (1.2 if kuehn > 0.0 else 0.0) * guckt
		augen.visible = guckt > 0.05
		augen.scale.y = 0.1 if fmod(uhr, 3.7) < 0.12 else 1.0
		augen.rotation.y = clampf(atan2(-(l.x), -(l.z - 4.7)), -0.6, 0.6)
		if hin and guckt > 0.9 and kuehn <= 0.0:
			ton("raschel", welt(Vector3(0, 1.5, 4.7)), 0.0, 0.7)

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "stiefel" and bei(s, welt(STIEFEL), 6.0):
			alle("stiefel")
			sp.fertig(z, s, 2.6)

	func fx(_was: String, _d: Array) -> void:
		kuehn = 6.0
		ton("creak", welt(STIEFEL), 0.0, 0.8)
		if not headless:
			main.notify_local("Du passt mit beiden Beinen in einen Stiefel.")
		spaeter(1.2, func():
			sagen(WORTE[0], Vector3(0, 5.0, 4.2))
			ton("sz_wal", welt(Vector3(0, 3, 4.7)), 0.0, 0.8)
			main._shake_near(mitte(), 0.2, 20.0))
		spaeter(4.6, func():
			sagen(WORTE[1], Vector3(0, 5.0, 4.2))
			ton("kicher", welt(Vector3(0, 3, 4.7)), 0.0, 0.5))

	func target() -> Array:
		return ["stiefel"] if kuehn <= 0.0 and schaut(welt(STIEFEL), 4.2, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Den Riesen-Stiefel anprobieren"

	func use(_t: Array) -> void:
		will("stiefel")


## Der Regenbogen hat ein Ende. Aber es hüpft weg, wenn man kommt. Beim dritten Mal bleibt es stehen.
class Regenbogen extends "res://ecke.gd":
	const WO := [Vector3(-3.6, 0, 1.6), Vector3(3.8, 0, -0.6), Vector3(0.4, 0, 3.4)]
	const FARBEN := [Color(0.91, 0.28, 0.25), Color(0.94, 0.54, 0.2), Color(0.96, 0.82, 0.25), Color(0.35, 0.72, 0.29), Color(0.29, 0.56, 0.88), Color(0.49, 0.34, 0.78)]
	var bogen: Node3D
	var topf: Node3D
	var stoff: StandardMaterial3D
	var pfad := 0.0
	var von := 0
	var warte := 0.0

	func bauen() -> void:
		bogen = gelenk(WO[mini(x(), 2)])
		bogen.rotation.y = PI * 0.5  # der andere Fuß steht jenseits vom Waldweg
		var m := teil("Regenbogen", Vector3.ZERO, 0.0, bogen)
		stoff = StandardMaterial3D.new()
		stoff.vertex_color_use_as_albedo = true
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
		stoff.albedo_color = Color(1, 1, 1, 0.75)
		m.material_override = stoff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 0.0
		topf = teil("FarbTopf", WO[2])
		von = mini(x(), 2)
		pfad = 1.0

	func zeigen() -> void:
		topf.visible = x() >= 2
		bogen.visible = not main.is_night()

	func nah(delta: float) -> void:
		var ziel := mini(x(), 2)
		if ziel != von and pfad >= 1.0:
			pfad = 0.0
		if pfad < 1.0:
			pfad = minf(1.0, pfad + delta * 1.1)
			var a: Vector3 = WO[von]
			bogen.position = a.lerp(WO[ziel], pfad) + Vector3(0, 3.0 * sin(PI * pfad), 0)
			if pfad >= 1.0:
				von = ziel
				ton("boing", welt(WO[ziel]), -2.0, 1.2)
				for i in 6:
					funken(WO[ziel] + Vector3(0, 0.4, 0), FARBEN[i], 8)
		else:
			bogen.position = WO[ziel]
		warte = maxf(0.0, warte - delta)
		var l := ich()
		if x() < 2 and pfad >= 1.0 and warte <= 0.0 and bogen.visible and Vector2(l.x - WO[ziel].x, l.z - WO[ziel].z).length() < 2.8:
			warte = 2.0
			will("huepf", ziel)

	func bitte(s: int, was: String, i: int) -> void:
		if not bei(s, mitte(), 9.0):
			return
		if was == "huepf" and x() == i and i < 2:
			alle("huepf", [i])
			merke(i + 1)
		elif was == "topf" and x() >= 2:
			alle("topf")
			sp.fertig(z, s, 1.2)

	func fx(was: String, d: Array) -> void:
		if was == "huepf":
			ton("kicher", welt(WO[clampi(int(d[0]), 0, 2)]), 0.0, 1.5)
			sagen("Hihi! Fang mich doch!" if int(d[0]) == 0 else "Na gut. Einmal noch!", WO[clampi(int(d[0]), 0, 2)] + Vector3(0, 2.6, 0), 2.2)
			return
		ton("sz_stern", welt(WO[2]), 0.0, 1.2)
		sagen("Es ist gar kein Gold. Es ist Farbe!", WO[2] + Vector3(0, 2.6, 0))
		for i in 12:
			spaeter(i * 0.12, func(): funken(WO[2] + P(i * 60.0, 0.6, 0.9), FARBEN[i % 6], 18))

	func target() -> Array:
		return ["topf"] if x() >= 2 and pfad >= 1.0 and schaut(welt(WO[2] + Vector3(0, 0.7, 0)), 3.4, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] In den Topf fassen"

	func use(_t: Array) -> void:
		will("topf")
