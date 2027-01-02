extends RefCounted
## Update 160, Orte mit Felsen und Hügeln: Wasserfall mit Raum, Echo-Schlucht, Stamm als Brücke, schlafender Hügel, Kegelhang.


## Hinter dem Wasserfall ist ein Raum. Dort badet ein Frosch und will nicht gestört werden.
class Wasserfall extends "res://ecke.gd":
	const WANNE := Vector3(0.3, 0, 1.6)
	const WORTE := ["He! Ich dusche gerade!", "Reichst du mir bitte die Seife?", "Danke. Jetzt noch singen: Quaaak la laaa!", "Wasserfall aus, bitte. Nein? Dann eben nicht."]
	var frosch: Node3D
	var auf := 0.0
	var drin_alt := false
	var satz := 0

	func bauen() -> void:
		fest("FallFels")
		teil("FallBecken")
		var w := teil("FallWasser")
		var fliesst := ShaderMaterial.new()  # Update 224: vorher hing da eine blaue Platte, jetzt fällt Wasser wie am Mega-Baum
		fliesst.shader = Shader.new()
		fliesst.shader.code = preload("res://mega_bau.gd").WASSER
		w.material_override = fliesst
		var see := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 1.9
		sm.bottom_radius = 1.9
		sm.height = 0.1
		sm.radial_segments = 12
		see.mesh = sm
		see.material_override = main.water_mat(0.0)
		see.position = Vector3(0, 0.1, -5.3)
		see.scale = Vector3(1.25, 1, 0.8)
		see.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(see)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.eigenklang.dauer("l_fall", w, Vector3(0, 1.0, -4.0), -6.0)
		teil("Wanne", WANNE)
		rohr(1.0, 0.9, WANNE)
		teil("FallLicht")
		frosch = modell("res://models/tiere.glb", "Frosch", WANNE + Vector3(0, 0.2, 0))
		frosch.scale = Vector3.ONE * 2.4
		staub(Vector3(0, 0.3, -5.0), Color(0.9, 0.97, 1.0), 26, 0.9, Vector3(0, 1.6, -0.5), 1.4, 0.12, 4.0)
		staub(WANNE + Vector3(0, 1.0, 0), Color(0.95, 1.0, 1.0), 8, 3.0, Vector3(0, 0.4, 0), 0.6, 0.1, -0.05)
		licht(Vector3(0, 2.6, 0.5), Color(0.55, 0.95, 1.0), 8.0, 1.8, true)

	func _drin(l: Vector3) -> bool:
		return Vector2(l.x, l.z).length() < 4.2 and l.z > -3.9

	func nah(delta: float) -> void:
		var l := ich()
		var drin := _drin(l) and l.y < 4.0
		if drin != drin_alt:
			drin_alt = drin
			ton("dampf", welt(Vector3(0, 1.5, -4.6)), 4.0, 1.2)
			for i in 3:
				funken(Vector3(-1.0 + i, 1.5, -4.6), Color(0.7, 0.9, 1.0), 14)
			if drin:
				will("rein")
		if fmod(uhr, 1.7) < delta and l.length() < 25.0:
			ton("dampf", welt(Vector3(0, 1.0, -5.0)), -10.0, 0.45)
		auf = move_toward(auf, 1.0 if drin else 0.35, delta * 2.0)
		frosch.position.y = WANNE.y + 0.1 + 0.75 * auf + 0.03 * sin(uhr * 2.0)
		frosch.rotation.y = lerp_angle(frosch.rotation.y, atan2(-(l.x - WANNE.x), -(l.z - WANNE.z)), minf(1.0, delta * 4.0))

	func bitte(s: int, was: String, _i: int) -> void:
		if not bei(s, mitte(), 8.0):
			return
		if was == "rein":
			satz = 1
			sp.fertig(z, s)
		elif was == "frosch":
			satz += 1
		else:
			return
		alle("sag", [satz])

	func fx(_was: String, d: Array) -> void:
		sagen(WORTE[(int(d[0]) - 1) % WORTE.size()], WANNE + Vector3(0, 2.2, 0))
		ton("ente", welt(WANNE), -7.0, 1.1 if int(d[0]) != 3 else 1.5)
		funken(WANNE + Vector3(0, 1.0, 0), Color(0.95, 1.0, 1.0), 12)

	func target() -> Array:
		return ["frosch"] if _drin(ich()) and schaut(welt(WANNE + Vector3(0, 1.1, 0)), 3.6, 0.72) else []

	func prompt(_t: Array) -> String:
		return "[E] Mit dem Frosch reden"

	func use(_t: Array) -> void:
		will("frosch")


## Zwei Felsen mit Gesicht antworten. Aber nicht das, was man gerufen hat.
class Echo extends "res://ecke.gd":
	const RUFE := [["HALLOOO!", "Selber hallo!", "Wer schreit denn da so?"], ["IST DA JEMAND?", "Nein.", "Doch, ich!"], ["BAUM FÄLLT!", "Wohin denn?", "Bitte nicht zu mir!"],
		["WIE HEISST DU?", "Echo.", "Ich auch!"], ["ICH BIN STARK!", "Ich bin ein Stein.", "Er gibt immer so an."], ["WAS GIBT ES ZU ESSEN?", "Steinsuppe.", "Schon wieder?"]]
	const STEIN := Vector3(0, 0, -2.6)
	var kiefer: Array = []
	var redet := [0.0, 0.0]
	## Update 216: Wer viermal hintereinander ruft, dem ist das Echo beleidigt. Dann schweigt es, bis man sich zweimal entschuldigt
	const GEDULD := 4
	const SCHMOLL := [["HALLOOO!", "...", "Wir reden nicht mehr mit dir."], ["ENTSCHULDIGUNG!", "Lauter! Und mit Gefühl!", "Ich habe nichts gehört. Hast du was gehört?"], ["ENTSCHULDIGUNG!!!", "Na gut. Aber nur, weil du so schön rufst.", "Ich habe sogar ein bisschen geweint. Steinchen."]]
	var n_ := 0
	var schnell := 0             # Host: Rufe kurz hintereinander
	var ruhig := 0.0
	var sauer := 0               # 0 gut gelaunt, 1 beleidigt, 2 halb versöhnt
	var pause := 0.0

	func bauen() -> void:
		fest("EchoL")
		fest("EchoR")
		teil("Rufstein", STEIN)
		rohr(0.5, 1.2, STEIN)
		kiefer = [teil("EchoKiefer", Vector3(-3.35, 1.55, 0), PI), teil("EchoKiefer", Vector3(3.35, 1.55, 0))]

	func lauf(delta: float) -> void:
		pause = maxf(0.0, pause - delta)
		ruhig += delta
		if ruhig > 25.0:
			schnell = 0
		wach = pause > 0.0 or schnell > 0

	func nah(delta: float) -> void:
		for i in 2:
			redet[i] = maxf(0.0, redet[i] - delta)
			kiefer[i].position.y = 1.55 - (0.3 * absf(sin(uhr * 9.0)) if redet[i] > 0.0 else 0.0) + (0.14 if sauer > 0 and redet[i] <= 0.0 else 0.0)  # beleidigt: Unterlippe hoch
			kiefer[i].rotation.z = 0.1 * sin(uhr * 1.5) if sauer > 0 else 0.0

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "ruf" and pause <= 0.0 and bei(s, welt(STEIN), 5.0):
			pause = 4.6
			wach = true
			ruhig = 0.0
			if sauer > 0:
				alle("sauer", [sauer, 0 if sauer == 2 else 2])
				if sauer == 2:
					main.funktionen.stumpf.lohn(s, "echo", 1, 3.0, "kokos", 1, "Das Echo hat dir verziehen. Und etwas herunterfallen lassen.")
				return
			schnell += 1
			if schnell >= GEDULD:
				schnell = 0
				alle("sauer", [0, 1])
				return
			n_ += 1
			alle("ruf", [(n_ - 1 + nr * 2) % RUFE.size()])
			if n_ >= 2:
				sp.fertig(z, s)

	func fx(was: String, d: Array) -> void:
		var r: Array = RUFE[clampi(int(d[0]), 0, RUFE.size() - 1)]
		if was == "sauer":
			r = SCHMOLL[clampi(int(d[0]), 0, 2)]
			sauer = int(d[1])
			if int(d[0]) == 2:
				spaeter(3.6, func():
					ton("kicher", welt(STEIN), 0.0, 0.6)
					main.confetti_at(welt(STEIN + Vector3(0, 3.0, 0))))
		pause = 4.6
		sagen(r[0], STEIN + Vector3(0, 2.4, 0), 1.2)
		ton("sz_horn", welt(STEIN), -8.0, 2.2)
		for i in 2:
			spaeter(1.3 + i * 1.7, func():
				redet[i] = 1.1
				sagen(r[1 + i], Vector3(-2.6 if i == 0 else 2.6, 3.4, 0), 1.6)
				ton("sz_wal", welt(kiefer[i].position), -2.0, 2.4 - 0.7 * i)
				main._shake_near(mitte(), 0.08, 12.0))

	func target() -> Array:
		return ["ruf"] if pause <= 0.0 and schaut(welt(STEIN + Vector3(0, 1.2, 0)), 3.4, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Sich beim Echo entschuldigen" if sauer > 0 else "[E] In die Schlucht rufen"

	func use(_t: Array) -> void:
		will("ruf")


## Ein trockener Stamm steht am Rand. Dreimal drücken, dann liegt er als Brücke über der Schlucht.
class Bruecke extends "res://ecke.gd":
	const FUSS := Vector3(-3.1, 3.0, 0)
	var stamm: Node3D
	var weg: CollisionShape3D
	var steht: CollisionShape3D
	var kipp := 0.0
	var wackel := 0.0
	var gemeldet := false
	var n_ := 0

	func bauen() -> void:
		fest("Schlucht")
		var b := teil("SchluchtBach")
		b.material_override = main.water_mat(0.02).duplicate()
		main.eigenklang.dauer("l_bach", b, Vector3.ZERO, -3.0)
		band(PackedVector3Array([Vector3(-5.2, 0.0, -7.5), Vector3(-5.2, 3.03, -4.1), Vector3(-5.2, 3.03, -3.6)]), PackedVector3Array([Vector3(-3.6, 0.0, -7.5), Vector3(-3.6, 3.03, -4.1), Vector3(-3.6, 3.03, -3.6)]))
		stamm = gelenk(FUSS)
		teil("Kippstamm", Vector3.ZERO, 0.0, stamm)
		stamm.set_meta("darf_rein", true)  # wurzelt im Rand der Schlucht (--u109check)
		steht = rohr(0.55, 4.0, FUSS)
		weg = kiste(Vector3(7.6, 0.4, 1.0), Vector3(0.6, 3.25, 0))
		kipp = 1.0 if x() > 0 else 0.0
		zeigen()

	func zeigen() -> void:
		weg.disabled = x() == 0
		steht.disabled = x() > 0

	func nah(delta: float) -> void:
		wackel = maxf(0.0, wackel - delta * 1.6)
		var alt := kipp
		if x() > 0:
			kipp = minf(1.0, kipp + delta * (0.25 + kipp * 2.2))
		if alt < 1.0 and kipp >= 1.0:
			ton("bumm", welt(Vector3(2, 3, 0)), -5.0, 0.8)
			main._shake_near(welt(Vector3(2, 3, 0)), 0.35, 20.0)
			for i in 5:
				funken(Vector3(-2.0 + i, 3.2, 0), Color(0.6, 0.5, 0.38), 16)
		stamm.rotation.z = -PI * 0.5 * kipp * kipp - 0.09 * sin(uhr * 16.0) * wackel
		stamm.position.y = FUSS.y + 0.02 * kipp
		var l := ich()
		if x() > 0 and l.x > 2.4 and l.x < 6.8 and absf(l.z) < 4.2 and l.y > 2.7:
			if not gemeldet:
				gemeldet = true
				will("drueben")
		elif l.y < 1.0:
			gemeldet = false

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "druck" and x() == 0 and bei(s, welt(FUSS), 4.0):
			n_ += 1
			alle("druck")
			if n_ >= 3:
				merke(1)
		elif was == "drueben" and x() > 0 and bei(s, welt(Vector3(4.5, 3, 0)), 5.0):
			alle("drueben")
			sp.fertig(z, s)

	func fx(was: String, _d: Array) -> void:
		if was == "druck":
			wackel = 1.0
			ton("kette", welt(FUSS), 2.0, 0.7)
			funken(FUSS + Vector3(0, 0.2, 0), Color(0.5, 0.35, 0.22), 14)
		else:
			sagen("Auf der Bank ist eingeritzt: Hier saß ich auch. Dein Opa.", Vector3(5.2, 4.9, 0), 5.0)
			ton("sz_stern", welt(Vector3(5, 3, 0)), -6.0, 1.2)

	func target() -> Array:
		return ["druck"] if x() == 0 and ich().y > 2.0 and schaut(welt(FUSS + Vector3(0, 1.4, 0)), 3.2, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Gegen den Stamm drücken"

	func use(_t: Array) -> void:
		will("druck")


## Der Hügel atmet, denn er schläft. Streicheln weckt ihn fast.
class Huegel extends "res://ecke.gd":
	const WORTE := ["Fünf Minuten noch ...", "Hihi, das kitzelt!", "Uaaah! Ist schon Frühling?"]
	var h: Node3D
	var zu: Array = []
	var auf_: Array = []
	var wach_t := 0.0
	var schau := 0
	var n_ := 0
	var ruck := 0.0
	static var fertig_: ConvexPolygonShape3D

	## einmal beim Laden (ecken.gd): mitten im Wald hielt das Rechnen das Bild 50 ms an
	func huelle() -> ConvexPolygonShape3D:
		if fertig_ == null:
			fertig_ = main.glb_mesh(EGLB, "Huegel").create_convex_shape(true, true)
		return fertig_

	func bauen() -> void:
		h = gelenk(Vector3.ZERO)
		teil("Huegel", Vector3.ZERO, 0.0, h)
		zu = []
		auf_ = []
		for s in [-1.2, 1.2]:
			zu.append(teil("HuegelZu", Vector3(s, 1.78, -3.75), 0.0, h))
			auf_.append(teil("HuegelAuf", Vector3(s, 1.72, -3.32), 0.0, h))
			auf_[-1].scale = Vector3.ONE * 0.9
		form(huelle())

	func nah(delta: float) -> void:
		wach_t = maxf(0.0, wach_t - delta)
		ruck = maxf(0.0, ruck - delta)
		var atem := sin(uhr * (1.1 if wach_t <= 0.0 else 2.4))
		h.scale = Vector3(1.0 + 0.012 * atem, 1.0 + 0.045 * atem, 1.0 + 0.012 * atem)
		h.rotation.z = 0.05 * sin(uhr * 24.0) * ruck
		for i in 2:
			var offen: bool = wach_t > 0.0 and (schau >= 3 or i == 0) and fmod(uhr, 3.1) > 0.14
			zu[i].visible = not offen
			auf_[i].visible = offen
			if offen:
				var l: Vector3 = ich() + Vector3(0, 1.4, 0) - auf_[i].position
				auf_[i].rotation.y = clampf(atan2(-l.x, -l.z), -0.6, 0.6)
		if wach_t <= 0.0 and fmod(uhr, 5.7) < delta and ich().length() < 25.0:
			ton("sz_schnarch", welt(Vector3(0, 1.2, -4)), -4.0, 0.8)

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "streichel" and bei(s, mitte(), 8.0):
			n_ = n_ % 3 + 1
			alle("streichel", [n_])
			if n_ == 3:
				sp.fertig(z, s)

	func fx(_was: String, d: Array) -> void:
		schau = clampi(int(d[0]), 1, 3)
		wach_t = 6.0
		ruck = 0.7
		sagen(WORTE[schau - 1], Vector3(0, 3.9, -3.4), 3.0)
		ton("schnurr", welt(Vector3(0, 1.2, -4)), 0.0, 0.6)
		if schau == 3:
			ton("sz_wal", welt(Vector3(0, 1.2, -4)), -2.0, 1.4)
			for i in 9:  # beim Gähnen fliegen Blüten hoch
				funken(P(i * 40.0, 2.4, 2.6), [Color(0.95, 0.45, 0.7), Color(1, 0.9, 0.5), Color(0.7, 0.5, 0.95)][i % 3], 14)

	func target() -> Array:
		return ["streichel"] if schaut(welt(Vector3(0, 1.4, -3.4)), 4.6, 0.7) else []

	func prompt(_t: Array) -> String:
		return "[E] Den Hügel streicheln"

	func use(_t: Array) -> void:
		will("streichel")


## Keil weg, und drei Stämme rollen den Hang hinunter in neun Kegel.
class Kegelhang extends "res://ecke.gd":
	const PROF := [Vector2(6.7, 3.0), Vector2(3.8, 3.0), Vector2(2.6, 2.3), Vector2(1.2, 1.35), Vector2(-0.4, 0.4), Vector2(-1.6, 0.02), Vector2(-9.0, 0.0)]
	const R := 0.42
	const DAUER := 9.0
	var st: Array = []
	var kegel: Array = []    # [node, start, wann um, Fallrichtung]
	var keil: Node3D
	var t := -1.0            # -1 steht bereit, sonst Sekunden seit dem Tritt
	var gezaehlt := false

	func bauen() -> void:
		fest("Hang")
		band(PackedVector3Array([Vector3(3.4, 0, -1.2), Vector3(3.4, 3.1, 3.4), Vector3(3.4, 3.1, 4.0)]), PackedVector3Array([Vector3(4.7, 0, -1.2), Vector3(4.7, 3.1, 3.4), Vector3(4.7, 3.1, 4.0)]))
		st = []
		for i in 3:
			st.append(teil("RollStamm"))
		keil = teil("Keil", Vector3(0, 3.02, 3.95), PI)
		kegel = []
		var i := 0
		for reihe in 3:
			for k in [2, 3, 4][reihe]:
				var p := Vector3((k - ([2, 3, 4][reihe] - 1) * 0.5) * 0.75, 0, -4.0 - reihe * 0.7)
				if i == 8:  # der letzte steht außen: kein Stamm trifft ihn, er wackelt nur und fällt dann von selbst
					p = Vector3(2.15, 0, -5.4)
				kegel.append([teil("Kegel", p), p, 8.4 if i == 8 else _wann(0, p.z + 0.75), 1.0 if i % 2 == 0 else -1.0])
				i += 1
		_stellen()

	func lauf(delta: float) -> void:
		if t >= 0.0 and t < DAUER:
			t += delta
		wach = t >= 0.0 and t < DAUER

	## wo liegt Stamm i jetzt?
	func _wo(i: int, zeit: float) -> float:
		var k := clampf((zeit - 0.3 - i * 1.9) / 3.0, 0.0, 1.0)
		return lerpf(4.35 + i * 0.86, -6.7 + i * 0.86, 1.0 - pow(1.0 - pow(k, 1.6), 1.5))

	func _wann(i: int, zz: float) -> float:
		var zeit := 0.0
		while zeit < DAUER and _wo(i, zeit) > zz:
			zeit += 0.05
		return zeit

	func _hoehe(zz: float) -> float:
		for i in PROF.size() - 1:
			if zz <= PROF[i].x and zz >= PROF[i + 1].x:
				return lerpf(PROF[i].y, PROF[i + 1].y, (PROF[i].x - zz) / (PROF[i].x - PROF[i + 1].x))
		return 0.0

	func _stellen() -> void:
		keil.visible = t < 0.0
		for i in 3:
			var oben := 4.35 + i * 0.86
			var zz := _wo(i, t)
			var k := (oben - zz) / 11.05
			st[i].position = Vector3(0, _hoehe(zz) + R + (0.25 * absf(sin(k * 19.0)) * (1.0 - k) if k > 0.3 else 0.0), zz)
			st[i].rotation.x = (oben - zz) / R * -1.0
			if t >= 0.0 and k > 0.0 and k < 1.0:
				platz_da(st[i].position - Vector3(0, st[i].position.y, 0), 1.9, 0.9)
		for i in kegel.size():
			var e: Array = kegel[i]
			var f := clampf((t - float(e[2])) * 2.6, 0.0, 1.0) if t >= 0.0 else 0.0
			var letzter: bool = e[2] > 8.0
			var wackel := sin(t * 14.0) * 0.16 * clampf(t - 6.6, 0.0, 1.0) if letzter and t > 0.0 and f <= 0.0 else 0.0
			e[0].rotation = Vector3(-1.45 * f, 0, (0.0 if letzter else 0.9 * e[3] * f) + wackel)
			if not letzter:  # fliegen im Bogen zur Seite, dort ist Platz
				e[0].position = e[1].lerp(Vector3(e[3] * (2.7 + 0.25 * (i % 3)), 0.16, -3.2 - 0.42 * i), f) + Vector3(0, 1.3 * sin(PI * f), 0)

	func nah(_delta: float) -> void:
		if t < 0.0:
			return
		var alt := t - _delta
		for e in kegel:
			if alt < float(e[2]) and t >= float(e[2]):
				ton("holzblock", welt(e[1]), 0.0, randf_range(0.9, 1.3))
		for i in 3:
			if fmod(t, 0.3) < _delta and t > 0.3 + i * 1.9 and t < 2.6 + i * 1.9:
				ton("stein", welt(st[i].position), -11.0, 0.7)
				funken(st[i].position - Vector3(0, R, 0), Color(0.45, 0.62, 0.3), 6)
		if t < DAUER:
			_stellen()
		if t > 8.6 and not gezaehlt:
			gezaehlt = true
			sagen("ALLE NEUNE!", Vector3(0, 3.0, -5.0), 4.0)
			ton("sz_stern", welt(Vector3(0, 1, -5)), 0.0, 1.0)
			for i in 6:
				funken(Vector3(-2.0 + i * 0.8, 1.0, -5.0), [Color(1, 0.8, 0.2), Color(0.9, 0.3, 0.25), Color(0.4, 0.7, 1)][i % 3], 16)

	func bitte(s: int, was: String, _i: int) -> void:
		if not bei(s, mitte(), 10.0):
			return
		if t >= 0.0 and t < DAUER:
			return
		if was == "keil":  # auch wenn hier noch alles umgekippt liegt: ein später Gast sieht den Hang fertig aufgebaut
			alle("los")
			sp.fertig(z, s, 8.8)
		elif was == "neu":
			alle("neu")

	func fx(was: String, _d: Array) -> void:
		t = 0.0 if was == "los" else -1.0
		wach = t >= 0.0
		gezaehlt = false
		ton("knack" if was == "los" else "klack", welt(Vector3(0, 3, 4)), 3.0, 0.8)
		if node:
			_stellen()

	func target() -> Array:
		if t < 0.0:
			return ["keil"] if schaut(welt(Vector3(0.6, 3.2, 3.95)), 4.6, 0.7) else []
		return ["neu"] if t >= DAUER and schaut(welt(Vector3(0, 0.6, -5.2)), 5.0, 0.6) else []

	func prompt(tt: Array) -> String:
		return "[E] Den Keil wegtreten" if tt[0] == "keil" else "[E] Alles wieder aufstellen"

	func use(tt: Array) -> void:
		will(tt[0])
