extends RefCounted
## Update 198 (139), neue geheime Orte: Faultier-Schaukel, Elefant in der Wanne, Riesen-Ei, Waschbär-Turm, Pilz-Karussell


## Anschubsen, bis das Faultier einmal ganz herumfliegt
class Schaukel extends "res://ecken_neu.gd":
	const OBEN := Vector3(0, 5.6, 1.0)
	const ZIEL := 6
	var sitz: Node3D
	var w := 0.0
	var v := 0.0
	var n := 0
	var ganz := -1.0

	func bauen() -> void:
		teil("Rand2")
		teil("SchaukelBaum", Vector3(OBEN.x, 0, OBEN.z))
		for q in [-1.0, 1.0]:
			rohr(0.5, 5.0, Vector3(q * 3.0, 0, OBEN.z))
		sitz = teil("SchaukelSitz", OBEN)
		teil("Faultier", Vector3.ZERO, 0.0, sitz)

	func nah(delta: float) -> void:
		if ganz >= 0.0:
			ganz += delta
			w = -TAU * smoothstep(0.0, 1.0, clampf(ganz / 2.2, 0.0, 1.0))
			if ganz >= 2.2:
				ganz = -1.0
				w = 0.0
				v = -1.6
		else:
			v += -1.75 * sin(w) * delta
			v *= 1.0 - 0.13 * delta
			w += v * delta
		sitz.rotation.x = w

	func bitte(s: int, _was: String, _i: int) -> void:
		if not darf(s, 7.0, 900) or Time.get_ticks_msec() < int(ms.get("zu", 0)):
			return
		if Time.get_ticks_msec() - int(ms.get("letzt", Time.get_ticks_msec())) > 9000:
			n = 0
		ms["letzt"] = Time.get_ticks_msec()
		n += 1
		alle("schub", [n])
		if n >= ZIEL:
			n = 0
			ms["zu"] = Time.get_ticks_msec() + 5000
			sp.fertig(z, s, 3.6)

	func fx(_was: String, d: Array) -> void:
		var k := int(d[0])
		if k >= ZIEL:
			ganz = 0.0
		else:
			v = (v if absf(v) > 0.05 else 0.01) + signf(v if absf(v) > 0.05 else 1.0) * 0.34
		if not hoert():
			return
		ton("creak", welt(OBEN), -4.0, 1.0 + 0.08 * k)
		if k >= ZIEL:
			ton("huiii", welt(OBEN), 2.0, 0.6)
			spaeter(2.3, func():
				sagen("Hui. Das war aber schnell. Noch mal. Morgen.", OBEN + Vector3(0, -1.6, -1.6), 5.0)
				bravo(OBEN + Vector3(0, -3.0, 0)))
		else:
			sagen(["Oh. Es geht los.", "Schööön.", "Etwas höher bitte.", "Ich sehe schon den Mond.", "Festhalten."][clampi(k - 1, 0, 4)], OBEN + Vector3(0, -1.6, -1.6), 2.6)

	func target() -> Array:
		return ["s"] if ganz < 0.0 and schaut(welt(OBEN + Vector3(0, -3.6, 0)), 4.6, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Faultier anschubsen"

	func use(_t: Array) -> void:
		will("s")


## Elefant Elfriede badet. Wer ihr den Rücken schrubbt, wird mitgeduscht.
class Elefant extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 1.4)
	const ZIEL := 4
	const DUSCHE := 6.0
	var rumpf: Node3D
	var kopf: Node3D
	var ohr: Array = []
	var ruessel: Array = []
	var buerste: Node3D
	var wasser: CPUParticles3D
	var n := 0
	var schrubb := 0.0
	var dusche := -1.0
	var wohin := 0.0

	func bauen() -> void:
		teil("Rand3")
		teil("Wanne", WO)
		rohr(2.45, 1.25, WO)
		rumpf = teil("ElefantRumpf", WO)
		kopf = teil("ElefantKopf", Vector3(0, 2.7, -0.1), 0.0, rumpf)
		ohr = [teil("ElefantOhrL", Vector3(-0.65, 0.4, -0.25), 0.0, kopf), teil("ElefantOhrR", Vector3(0.65, 0.4, -0.25), 0.0, kopf)]
		ruessel = [teil("Ruessel1", Vector3(0, 0.12, -1.02), 0.0, kopf)]
		for i in [2, 3]:
			ruessel.append(teil("Ruessel%d" % i, Vector3(0, 0, -0.6), 0.0, ruessel[-1]))
		buerste = teil("Buerste", WO + Vector3(-2.75, 0.35, -0.6))
		wasser = staub(Vector3(0, 0, -0.75), Color(0.55, 0.85, 1.0), 130, 1.5, Vector3(0, 0, -7.5), 0.1, 0.1, 9.0, ruessel[2])
		wasser.spread = 9.0
		wasser.local_coords = false
		wasser.emitting = false

	func nah(delta: float) -> void:
		schrubb = maxf(0.0, schrubb - delta)
		if dusche >= 0.0:
			dusche += delta
			if dusche > DUSCHE:
				dusche = -1.0
		var spritzt := dusche > 1.2 and dusche < DUSCHE - 1.0
		an(wasser, spritzt)
		var l := ich()
		var ziel := 0.0
		if l.length() < 14.0:
			ziel = clampf(atan2(-(l.x - WO.x), -(l.z - WO.z)), -0.8, 0.8)
		kopf.rotation.y = lerp_angle(kopf.rotation.y, wohin if dusche >= 0.0 else ziel, minf(1.0, delta * 2.5))
		var hoch := 1.0 if dusche >= 0.0 else 0.0
		for i in 3:
			var ruhig: float = [-0.75, -0.35, 0.5][i] + 0.12 * sin(uhr * 1.3 + i)
			var auf: float = [0.45, 0.3, -0.15 + 0.12 * sin(uhr * 4.0)][i]
			ruessel[i].rotation.x = lerpf(ruessel[i].rotation.x, lerpf(ruhig, auf, hoch), minf(1.0, delta * 3.5))
		for i in 2:
			ohr[i].rotation.y = (1.0 if i else -1.0) * (0.25 + (0.35 + 0.2 * schrubb) * sin(uhr * (2.0 + 5.0 * minf(1.0, schrubb))))
		rumpf.position.y = WO.y + 0.05 * sin(uhr * 1.5) + 0.06 * sin(uhr * 13.0) * minf(1.0, schrubb)
		if schrubb > 0.0:
			var w := uhr * 9.0
			buerste.position = WO + Vector3(-1.25 + 0.3 * sin(w), 2.35 + 0.25 * cos(w), -0.45)
			buerste.rotation = Vector3(0.0, 0, 1.0)
		else:
			buerste.position = WO + Vector3(-2.72, 0.05, -0.9)
			buerste.rotation = Vector3(0, 0, -0.12)

	func bitte(s: int, _was: String, _i: int) -> void:
		if not darf(s, 8.0, 900) or Time.get_ticks_msec() < int(ms.get("zu", 0)):
			return
		n += 1
		alle("schrubb", [n, s])
		if n >= ZIEL:
			n = 0
			ms["zu"] = Time.get_ticks_msec() + int(DUSCHE * 1000.0) + 500
			sp.fertig(z, s, 4.4)

	func fx(_was: String, d: Array) -> void:
		var k := int(d[0])
		schrubb = 1.3
		if k >= ZIEL:
			dusche = 0.0
			var p = main._player(int(d[1]))
			var l := hier(p.global_position) if p else Vector3(0, 0, -5)
			wohin = clampf(atan2(-(l.x - WO.x), -(l.z - WO.z)), -1.1, 1.1)
		if not hoert():
			return
		ton("blubber", welt(WO), -2.0, 1.2)
		ton("slap", welt(WO), -6.0, 1.3)
		funken(WO + Vector3(-1.2, 2.4, -0.4), Color(0.95, 0.98, 1.0), 14)
		if k >= ZIEL:
			ton("ei_trompete", welt(WO), 2.0, 0.6)
			sagen("Törööö! Dusche für alle!", WO + Vector3(0, 5.0, 0), 4.0)
			spaeter(1.3, func(): ton("spritz", welt(WO), 2.0))
			spaeter(3.0, func(): ton("spritz", welt(WO), 0.0, 0.9))
		else:
			sagen(["Ein bisschen weiter links.", "Oh ja. Genau da.", "Und hinter den Ohren?"][clampi(k - 1, 0, 2)], WO + Vector3(0, 5.0, 0), 2.4)

	func target() -> Array:
		return ["s"] if dusche < 0.0 and schaut(welt(WO + Vector3(0, 1.4, 0)), 5.2, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Elefant schrubben"

	func use(_t: Array) -> void:
		will("s")


## Dreimal wärmen, dann schlüpft jemand. Er bleibt und freut sich jedes Mal, wenn man wiederkommt.
class RiesenEi extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 1.0)
	const ZIEL := 3
	var unten_: Node3D
	var oben: Node3D
	var dino: Node3D
	var dkopf: Node3D
	var wackel := 0.0
	var raus := -1.0
	var ort_ := Vector3(1.0, 0, -2.4)
	var hops := 0.0
	var freude := 0.0
	var gesehen_ := false

	func bauen() -> void:
		teil("Rand1")
		teil("EiNest", WO)
		rohr(1.7, 0.35, WO)
		rohr(1.05, 2.5, WO + Vector3(0, 0.3, 0))
		unten_ = teil("EiUnten", WO)
		oben = teil("EiOben", WO + Vector3(0, 1.7, 0))
		dino = gelenk(ort_)
		teil("DinoRumpf", Vector3.ZERO, 0.0, dino)
		dkopf = teil("DinoKopf", Vector3(0, 1.05, -0.02), 0.0, dino)
		gesehen_ = false

	func nah(delta: float) -> void:
		var da := x() >= ZIEL
		wackel = maxf(0.0, wackel - delta)
		if raus >= 0.0:
			raus += delta
			if raus > 4.0:
				raus = -1.0
		var k := clampf(raus / 1.6, 0.0, 1.0) if raus >= 0.0 else (1.0 if da else 0.0)
		unten_.rotation = Vector3(0.1 * sin(uhr * 17.0) * wackel, 0, 0.12 * sin(uhr * 14.0) * wackel + 0.012 * sin(uhr * 1.7) * float(not da))
		oben.position = (WO + Vector3(0, 1.7, 0)).lerp(WO + Vector3(-2.7, 1.32, 0.8), k) + Vector3(0, 3.4 * 4.0 * k * (1.0 - k) * 0.5, 0)
		oben.rotation = Vector3(0, 0, PI * k) if k > 0.0 else unten_.rotation
		dino.visible = da or raus >= 0.0
		if not dino.visible:
			return
		if raus >= 0.0 and raus < 3.0:   # guckt heraus und hüpft dann vor den Spieler
			var j := smoothstep(1.4, 2.6, raus)
			dino.position = (WO + Vector3(0, 1.0, 0)).lerp(ort_, j) + Vector3(0, 1.8 * 4.0 * j * (1.0 - j) * 0.5, 0)
			dino.scale = Vector3.ONE * (0.75 + 0.25 * j)
			return
		freude = maxf(0.0, freude - delta)
		var l := ich()
		var weit := Vector2(l.x - dino.position.x, l.z - dino.position.z).length()
		var ziel := Vector3(3.4 * sin(uhr * 0.5), 0, -2.6 + 1.0 * cos(uhr * 0.9))
		if l.length() < 11.0:   # kommt angelaufen
			var hin := Vector3(l.x, 0, l.z) + Vector3(dino.position.x - l.x, 0, dino.position.z - l.z).normalized() * 1.7
			ziel = hin if hin.length() < 6.0 and Vector2(hin.x - WO.x, hin.z - WO.z).length() > 2.4 else ort_
			if not gesehen_:
				gesehen_ = true
				freude = 2.0
				ton("kueken", dino.global_position, 0.0, 0.7)
				sagen("Roooar! Du bist wieder da!", dino.position + Vector3(0, 2.7, 0), 3.0)
		elif l.length() > 24.0:
			gesehen_ = false
		var weg := ziel - Vector3(dino.position.x, 0, dino.position.z)
		var geht := weg.length() > 0.25
		if geht:
			var schritt := weg.limit_length(delta * (3.4 if weit > 3.0 else 1.8))
			var neu := Vector3(dino.position.x, 0, dino.position.z) + schritt
			var vom := Vector2(neu.x - WO.x, neu.z - WO.z)
			if vom.length() < 2.5:   # außen um das Nest herum
				vom = vom.normalized() * 2.5
				neu = Vector3(WO.x + vom.x, 0, WO.z + vom.y)
			dino.position = Vector3(neu.x, dino.position.y, neu.z)
		var schau := weg if geht and weit > 3.0 else l - dino.position
		dino.rotation.y = lerp_angle(dino.rotation.y, atan2(-schau.x, -schau.z), minf(1.0, delta * 6.0))
		hops += delta * (12.0 if geht or freude > 0.0 else 2.0)
		dino.position.y = absf(sin(hops)) * (0.5 if freude > 0.0 else (0.12 if geht else 0.0))
		dino.scale = Vector3.ONE
		dkopf.rotation = Vector3(0.1 * sin(uhr * 2.2), 0, 0.14 * sin(uhr * 1.4))

	func bitte(s: int, was: String, _i: int) -> void:
		if not darf(s, 11.0, 1500):
			return
		if was == "warm" and x() < ZIEL:
			var n := x() + 1
			merke(n)
			alle("warm", [n])
			if n >= ZIEL:
				sp.fertig(z, s, 4.2)
		elif was == "kraul" and x() >= ZIEL:
			alle("kraul")

	func fx(was: String, d: Array) -> void:
		if was == "kraul":
			freude = 2.4
			if hoert():
				ton("herz", dino.global_position)
				ton("kueken", dino.global_position, -2.0, 0.75)
				funken(dino.position + Vector3(0, 1.8, 0), BUNT[5], 14)
				sagen(["Mama?", "Roar. Leise, damit keiner Angst hat.", "Ich wachse. Ein bisschen. Glaube ich."][randi() % 3], dino.position + Vector3(0, 2.7, 0), 3.0)
			return
		var n := int(d[0])
		wackel = 1.6
		if n >= ZIEL:
			raus = 0.0
			gesehen_ = true
		if not hoert():
			return
		ton("knack", welt(WO), 0.0, 0.8 + 0.15 * n)
		if n < ZIEL:
			sagen(["Tock. Tock.", "Tock tock tock! Da will jemand raus."][n - 1], WO + Vector3(0, 3.8, 0), 3.0)
		else:
			ton("pop", welt(WO), 4.0, 0.7)
			funken(WO + Vector3(0, 1.9, 0), Color(0.96, 0.9, 0.76), 30)
			spaeter(2.7, func():
				sagen("Roooar!", ort_ + Vector3(0, 2.7, 0), 3.0)
				ton("kueken", welt(ort_), 2.0, 0.6)
				bravo(ort_ + Vector3(0, 1.6, 0)))

	func target() -> Array:
		if x() < ZIEL:
			return ["warm"] if wackel <= 0.0 and schaut(welt(WO + Vector3(0, 1.4, 0)), 3.8, 0.55) else []
		return ["kraul"] if raus < 0.0 and freude <= 0.0 and schaut(dino.global_position + Vector3(0, 1.0, 0), 3.0, 0.7) else []

	func prompt(t: Array) -> String:
		return "[E] Ei wärmen" if t[0] == "warm" else "[E] Dino streicheln"

	func use(t: Array) -> void:
		will(t[0])


## Der Waschbär will den höchsten Turm im Wald. Acht Steine, und jeder wackelt mehr.
class Turm extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 0.4)
	const ZIEL := 8
	const H := 0.42
	var steine: Array = []
	var baer: Node3D
	var arme: Array = []
	var n := 0
	var hn := 0                  # Zähler beim Host, n ist nur das Bild
	var weg := -1.0
	var jubel := 0.0
	var wurf: Array = []

	func _init() -> void:
		wach = true

	func sagen(text: String, wo: Vector3, sek := 3.5) -> void:   # Update 217: Waschbären halten Schilder hoch
		if _b == null and not headless and node:
			_b = preload("res://waschschild.gd").neu(main, node, wo + Vector3(0.3, -1.0, 0))
		super(text, wo, sek)

	func stand() -> Array:
		return [hn]

	func setze(d: Array) -> void:
		hn = int(d[0])
		if weg < 0.0:
			n = hn

	func bauen() -> void:
		n = hn   # die anderen haben vielleicht schon gestapelt
		teil("Rand2")
		teil("TurmSockel", WO)
		rohr(0.95, 1.6, WO)
		teil("TurmVorrat", WO + Vector3(-2.7, 0, 0.6))
		baer = teil("WaschKoerper", WO + Vector3(2.1, 0, -0.5), 0.35)
		arme = [teil("WaschArm", Vector3(-0.3, 0.85, 0), 0.0, baer), teil("WaschArm", Vector3(0.3, 0.85, 0), 0.0, baer)]
		steine = []
		wurf = []
		for i in ZIEL:
			var s := teil("TurmStein%d" % (i % 3 + 1), Vector3.ZERO, i * 1.9)
			s.scale = Vector3.ONE * (1.25 - 0.085 * i)
			steine.append(s)
			wurf.append(Vector3(cos(i * 2.4), 0, sin(i * 2.4)))

	func nah(delta: float) -> void:
		jubel = maxf(0.0, jubel - delta)
		if weg >= 0.0:
			weg += delta
			if weg > 2.6:
				weg = -1.0
				n = 0
		var y := 0.36
		var schief := 0.012 * n * sin(uhr * 1.9)
		for i in ZIEL:
			var s: Node3D = steine[i]
			s.visible = i < n
			if i >= n:
				s.position = WO + Vector3(0, y + 1.2, 0)   # von hier fällt der nächste herunter
				continue
			var gr := 1.25 - 0.085 * i
			var soll := WO + Vector3(schief * i + 0.05 * sin(i * 2.7), y, 0.04 * cos(i * 3.3) + schief * i * 0.5)
			y += H * gr
			if weg >= 0.0:
				var r: float = 0.9 + 0.28 * i
				soll += wurf[i] * r * minf(1.0, weg * 1.8)
				soll.y = maxf(0.12, soll.y - 7.0 * weg * weg)
				s.rotation.x += delta * 5.0 * float(soll.y > 0.13)
				s.position = soll
			else:
				s.rotation.x = 0.0
				s.position = s.position.lerp(soll, minf(1.0, delta * 9.0))
		var l := ich() - baer.position
		if l.length() < 12.0:
			baer.rotation.y = lerp_angle(baer.rotation.y, atan2(-l.x, -l.z), minf(1.0, delta * 3.0))
		baer.position.y = 0.4 * absf(sin(uhr * 7.0)) * minf(1.0, jubel)
		for i in 2:
			arme[i].rotation.x = lerpf(arme[i].rotation.x, (1.2 + 0.4 * sin(uhr * 12.0 + i * PI)) if jubel > 0.0 or weg >= 0.0 else 0.15 * sin(uhr * 2.0 + i), minf(1.0, delta * 9.0))

	func bitte(s: int, _was: String, _i: int) -> void:
		if not darf(s, 7.0, 800) or Time.get_ticks_msec() < int(ms.get("zu", 0)):
			return
		if hn >= 4 and hn < ZIEL - 1 and randf() < 0.22:
			alle("kracks", [hn + 1])
			hn = 0
			ms["zu"] = Time.get_ticks_msec() + 3000
			return
		hn = 1 if hn >= ZIEL else hn + 1
		alle("stein", [hn])
		if hn >= ZIEL:
			ms["zu"] = Time.get_ticks_msec() + 4000
			sp.fertig(z, s, 2.6)

	func fx(was: String, d: Array) -> void:
		n = int(d[0])
		var wo_b := baer.position + Vector3(0, 2.4, 0) if baer else Vector3.ZERO
		if was == "kracks":
			weg = 0.0
			if hoert():
				ton("rumpel", welt(WO), 2.0)
				ton("ei_wehwah", welt(WO), -4.0)
				sagen("Neiiin! Der war fast fertig! Noch mal von vorn.", wo_b, 4.0)
			else:
				weg = -1.0
				n = 0
			return
		weg = -1.0
		if not hoert():
			return
		ton("stein", welt(WO), -2.0, 0.8 + 0.06 * n)
		if n >= ZIEL:
			jubel = 5.0
			sagen("Der höchste Turm im ganzen Wald! Keiner atmet!", wo_b, 5.0)
			bravo(WO + Vector3(0, 4.4, 0))
		elif n in [1, 4, 6]:
			sagen({1: "Schön vorsichtig.", 4: "Jetzt wird es wackelig.", 6: "Nicht niesen!"}[n], wo_b, 2.6)

	func target() -> Array:
		return ["s"] if weg < 0.0 and jubel <= 0.0 and schaut(welt(WO + Vector3(0, 1.2, 0)), 3.8, 0.55) else []

	func prompt(_t: Array) -> String:
		return "[E] Stein auflegen"

	func use(_t: Array) -> void:
		will("s")


## Ein Pilz, der sich dreht. Draufstehen und mitfahren.
class Karussell extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 0.8)
	const VMAX := 1.1
	const LIED := [7, 0, 9, 4, 12, 7, 11, 2, 9, 5, 14, 9, 7, 11, 4, 2]
	var pilz: Node3D
	var v := 0.0
	var w := 0.0
	var ton_t := 0.0
	var ton_i := 0

	func _init() -> void:
		wach = true

	func bauen() -> void:
		teil("Rand3")
		teil("KarussellFuss", WO)
		pilz = teil("PilzKarussell", WO)
		pilz.rotation.y = w
		rohr(3.05, 0.45, WO)
		rohr(0.5, 4.0, WO)
		var t := CylinderShape3D.new()
		t.radius = 3.6
		t.height = 0.5
		form(t, Vector3(0, 0.0, 0.8))   # flache Stufe am Rand
		licht(WO + Vector3(0, 3.4, 0), Color(1.0, 0.8, 0.5), 8.0, 1.8)

	func lauf(delta: float) -> void:
		v = move_toward(v, 0.0, delta * 0.035)
		if node == null:
			w = wrapf(w + v * delta, -PI, PI)

	func physik(delta: float) -> void:
		w = wrapf(w + v * delta, -PI, PI)
		var alt := pilz.global_transform
		pilz.rotation.y = w
		if v > 0.0:
			mitnehmen(alt, pilz.global_transform, AABB(Vector3(-3.0, 0.3, -3.0), Vector3(6.0, 3.2, 6.0)))

	func nah(delta: float) -> void:
		if v < 0.08:
			return
		ton_t -= delta
		if ton_t <= 0.0:
			ton_t = 0.24 / clampf(0.5 + v, 0.6, 1.4)
			note(LIED[ton_i], WO + Vector3(0, 4.0, 0), -8.0 if ton_i % 4 else -3.0)
			ton_i = (ton_i + 1) % LIED.size()

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 7.0, 500):
			v = minf(VMAX, v + 0.3)
			alle("schub", [v, w])
			if v > 0.8:
				sp.fertig(z, s, 2.6)

	func fx(_was: String, d: Array) -> void:
		v = float(d[0])
		w = float(d[1])
		if hoert():
			ton("schwung", welt(WO), -4.0, 0.9 + v * 0.3)
			ton("creak", welt(WO), -8.0, 1.2)

	func stand() -> Array:
		return [v, w] if v > 0.0 else []

	func setze(d: Array) -> void:
		v = float(d[0])
		if absf(angle_difference(w, float(d[1]))) > 0.15:
			w = float(d[1])

	func target() -> Array:
		return ["s"] if schaut(welt(WO + Vector3(0, 1.0, 0)), 5.0, 0.5) else []

	func prompt(_t: Array) -> String:
		return "[E] Anschieben"

	func use(_t: Array) -> void:
		will("s")
