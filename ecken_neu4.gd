extends RefCounted
## Update 198 (149): vier große Orte, die erst ab Runde 2 im Wald stehen, in Zone 18 und 22 (runde_orte.SPAET)


## Ein Leuchtturm mitten im Wald. Die Krabbe macht das Licht an, dann sieht man ihn von weit weg.
class Leuchtturm extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 1.6)
	var lampe: Node3D
	var strahl: Node3D
	var krabbe: Node3D
	var hell := 0.0
	var winkt := 0.0

	func bauen() -> void:
		teil("Rand2")
		teil("Leuchtturm", WO).visibility_range_end = 0.0
		rohr(1.75, 9.0, WO)
		lampe = teil("TurmLampe", WO + Vector3(0, 9.95, 0))
		krabbe = teil("Krabbe", Vector3(-1.9, 0, -2.0))
		strahl = gelenk(WO + Vector3(0, 9.95, 0))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.86, 0.5, 0.13)
		for q in [-1.0, 1.0]:
			var c := CylinderMesh.new()
			c.top_radius = 0.35
			c.bottom_radius = 3.2
			c.height = 26.0
			c.radial_segments = 16
			c.cap_top = false
			c.cap_bottom = false
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.rotation.x = q * PI * 0.5
			mi.position = Vector3(0, 0, -q * 13.4)
			strahl.add_child(mi)

	func nah(delta: float) -> void:
		var an_ := x() > 0
		hell = move_toward(hell, 1.0 if an_ else 0.0, delta * 0.7)
		lampe.rotation.y += delta * 0.7 * hell
		strahl.rotation.y = lampe.rotation.y
		strahl.visible = hell > 0.05
		strahl.scale = Vector3(1, 1, maxf(0.05, hell))
		winkt = maxf(0.0, winkt - delta)
		var l := ich()
		krabbe.position.x = -1.9 + 0.7 * sin(uhr * (0.7 + 2.5 * minf(1.0, winkt)))
		krabbe.position.y = 0.05 * absf(sin(uhr * 9.0)) + 0.4 * absf(sin(uhr * 6.0)) * minf(1.0, winkt)
		if l.length() < 12.0:
			krabbe.rotation.y = lerp_angle(krabbe.rotation.y, atan2(-(l.x - krabbe.position.x), -(l.z - krabbe.position.z)), minf(1.0, delta * 4.0))

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 9.0, 1500):
			merke(0 if x() > 0 else 1)
			alle("licht", [x()])
			sp.fertig(z, s, 3.0)

	func fx(_was: String, d: Array) -> void:
		winkt = 3.0
		if not hoert():
			return
		ton("klack", welt(Vector3(0, 2, 0)), 2.0, 0.6)
		if int(d[0]) > 0:
			sagen("Endlich Licht! Jetzt findet mich vielleicht auch das Meer.", krabbe.position + Vector3(0, 2.0, 0), 5.0)
			spaeter(0.8, func(): ton("sz_horn", welt(WO + Vector3(0, 9, 0)), 0.0, 0.8))
		else:
			sagen("Gut. Strom sparen.", krabbe.position + Vector3(0, 2.0, 0), 3.0)

	func target() -> Array:
		return ["tipp"] if winkt < 1.5 and (schaut(welt(Vector3(0, 1.1, 0)), 4.0, 0.6) or schaut(welt(krabbe.position + Vector3(0, 0.5, 0)), 3.0, 0.75)) else []

	func prompt(_t: Array) -> String:
		return "[E] Licht ausmachen" if x() > 0 else "[E] Licht anmachen"

	func use(_t: Array) -> void:
		will("tipp")


## Im Teich schaut ein Sehrohr heraus. Wer anklopft, lernt den Kapitän kennen.
class UBoot extends "res://ecken_neu.gd":
	const WO := Vector3(0, 0, 0.9)
	const DAUER := 13.0
	const TIEF := -2.75
	var boot: Node3D
	var rohr_: Node3D
	var luke: Node3D
	var affe: Node3D
	var schraube: Node3D
	var blasen: CPUParticles3D
	var auf := -1.0
	var spruch := 0

	func bauen() -> void:
		teil("Rand1")
		teil("UBootTeich", WO)
		boot = gelenk(WO + Vector3(0, TIEF, 0))
		boot.rotation.y = PI * 0.5 + 0.25
		teil("UBoot", Vector3.ZERO, 0.0, boot)
		rohr_ = teil("Sehrohr", Vector3(0, 2.2, 0.75), 0.0, boot)
		schraube = teil("UBootSchraube", Vector3(0, 0.95, 3.0), PI * 0.5, boot)
		luke = gelenk(Vector3(0, 2.8, 0.6), boot)
		teil("UBootLuke", Vector3(0, 0, -0.5), 0.0, luke)
		affe = teil("AffeKopf", Vector3(0, 1.9, 0.1), 0.0, boot)
		teil("KapitaensMuetze", Vector3(0, 0.68, 0), 0.0, affe)
		blasen = staub(WO + Vector3(0, 0.1, 0), Color(0.8, 0.95, 1.0), 40, 1.1, Vector3(0, 1.6, 0), 1.6, 0.14, 1.5)
		blasen.emitting = false

	func nah(delta: float) -> void:
		var k := 0.0
		var k2 := 0.0
		if auf >= 0.0:
			auf += delta
			k = smoothstep(0.2, 2.4, auf) * (1.0 - smoothstep(DAUER - 3.0, DAUER - 0.6, auf))
			k2 = smoothstep(2.6, 3.6, auf) * (1.0 - smoothstep(DAUER - 4.4, DAUER - 3.4, auf))
			if auf > DAUER:
				auf = -1.0
		an(blasen, auf >= 0.0 and (auf < 2.6 or auf > DAUER - 3.0))
		boot.position.y = lerpf(TIEF, -0.75, k) + 0.07 * sin(uhr * 1.4)
		boot.rotation.z = 0.04 * sin(uhr * 1.1) * k
		luke.rotation.x = 1.9 * k2
		affe.position.y = 1.9 + 0.85 * k2
		affe.visible = k2 > 0.01
		schraube.rotation.z += delta * (1.0 + 9.0 * k * (1.0 - k2))
		var l := ich()
		if l.length() < 30.0:   # Sehrohr und Kapitän schauen einen an
			var b := boot.transform.affine_inverse() * l
			var ziel := atan2(-b.x, -b.z)
			rohr_.rotation.y = lerp_angle(rohr_.rotation.y, ziel, minf(1.0, delta * 2.0))
			affe.rotation.y = lerp_angle(affe.rotation.y, ziel, minf(1.0, delta * 4.0))

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 9.0, 300) and Time.get_ticks_msec() > int(ms.get("zu", 0)):
			ms["zu"] = Time.get_ticks_msec() + int(DAUER * 1000.0) + 300
			alle("auf", [randi() % 3])
			sp.fertig(z, s, 5.0)

	func fx(_was: String, d: Array) -> void:
		auf = 0.0
		spruch = int(d[0])
		if not hoert():
			return
		ton("klopf", welt(WO), 2.0)
		ton("blubber", welt(WO), 2.0, 0.7)
		spaeter(1.8, func(): ton("platsch", welt(WO), 2.0, 0.7))
		spaeter(2.8, func(): ton("tuer", welt(WO), -2.0, 1.3))
		spaeter(3.4, func():
			ton("bahn_pfiff", welt(WO), -8.0, 1.5)
			sagen(["Ahoi! Ist das hier die Nordsee?", "Ahoi! Ich fahre seit acht Jahren im Kreis.", "Ahoi! Hast du einen Fisch gesehen? Ich nicht."][spruch], WO + Vector3(0, 4.0, 0), 5.0))

	func target() -> Array:
		return ["tipp"] if auf < 0.0 and schaut(welt(WO + Vector3(0, 0.7, 0)), 6.4, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Beim U-Boot anklopfen"

	func use(_t: Array) -> void:
		will("tipp")


## Drache Zündel macht Popcorn. Man legt den Mais hin, er macht den Rest.
class Drache extends "res://ecken_neu.gd":
	const WO := Vector3(0.6, 0, 2.4)
	const PFANNE := Vector3(0.2, 0, -1.0)
	const DAUER := 11.0
	var kopf: Node3D
	var fluegel: Array = []
	var mais: Node3D
	var feuer: CPUParticles3D
	var pop: CPUParticles3D
	var liegt: MultiMesh
	var t := -1.0

	func bauen() -> void:
		teil("Rand3")
		var r := teil("DracheRumpf", WO)
		rohr(1.05, 2.6, WO)
		kopf = teil("DracheKopf", Vector3(0, 2.5, -0.1), 0.0, r)
		fluegel = [teil("DracheFluegelL", Vector3(-0.55, 1.9, 0.45), 0.0, r), teil("DracheFluegelR", Vector3(0.55, 1.9, 0.45), 0.0, r)]
		teil("PopPfanne", PFANNE)
		rohr(1.1, 0.85, PFANNE)
		teil("MaisKiste", Vector3(-2.7, 0, -1.6), 0.5)
		kiste(Vector3(1.3, 0.6, 1.0), Vector3(-2.7, 0.3, -1.6))
		mais = teil("MaisInPfanne", PFANNE)
		feuer = staub(Vector3(0, 0.38, -1.35), Color(1.0, 0.55, 0.15), 90, 0.55, Vector3(0, -3.6, -5.2), 0.12, 0.24, 0.0, kopf)
		feuer.spread = 12.0
		feuer.local_coords = false
		feuer.emitting = false
		pop = staub(PFANNE + Vector3(0, 1.0, 0), Color.WHITE, 70, 1.7, Vector3(0, 7.5, 0), 0.5, 0.1, 9.0)
		pop.mesh = main.glb_mesh(NGLB, "PopKorn")
		pop.scale_amount_min = 1.2
		pop.scale_amount_max = 2.2
		pop.emitting = false
		var weiss := StandardMaterial3D.new()
		weiss.albedo_color = Color(1.0, 0.96, 0.84)
		liegt = schwarm(main.glb_mesh(NGLB, "PopKorn"), 60, weiss)
		for i in 60:
			liegt.set_instance_color(i, Color.WHITE)
		_streuen(1.0 if gefunden() else 0.0)

	## Popcorn, das danach herumliegt
	func _streuen(k: float) -> void:
		for i in 60:
			var w := i * 2.4
			var r := 1.3 + 2.6 * float(i % 17) / 17.0
			liegt.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)).scaled(Vector3.ONE * maxf(0.001, k * 1.9)), PFANNE + Vector3(cos(w) * r, 0.08, sin(w) * r)))

	func nah(delta: float) -> void:
		if t >= 0.0:
			var alt := t
			t += delta
			if alt < 6.0 and t >= 6.0:
				_streuen(1.0)
			if t > DAUER:
				t = -1.0
		mais.visible = t >= 0.0 and t < 4.0
		an(feuer, t > 1.6 and t < 3.4)
		an(pop, t > 3.6 and t < 7.0)
		var luft := t >= 0.0 and t < 1.6
		kopf.rotation.x = lerpf(kopf.rotation.x, 0.35 if luft else (-0.3 if t >= 1.6 and t < 3.6 else 0.06 * sin(uhr * 1.3)), minf(1.0, delta * 5.0))
		var l := ich()
		var ziel := clampf(atan2(-(l.x - WO.x), -(l.z - WO.z)), -0.8, 0.8) if t < 0.0 or t > 4.0 else atan2(-(PFANNE.x - WO.x), -(PFANNE.z - WO.z))
		kopf.rotation.y = lerp_angle(kopf.rotation.y, ziel if l.length() < 16.0 else 0.0, minf(1.0, delta * 4.0))
		var schlag := 0.25 * sin(uhr * 1.6) + (0.7 * sin(uhr * 13.0) if t > 3.6 and t < 7.0 else 0.0)
		fluegel[0].rotation.y = -schlag
		fluegel[1].rotation.y = schlag

	func bitte(s: int, _was: String, _i: int) -> void:
		if darf(s, 9.0, 300) and Time.get_ticks_msec() > int(ms.get("zu", 0)):
			ms["zu"] = Time.get_ticks_msec() + int(DAUER * 1000.0) + 300
			alle("mais")
			sp.fertig(z, s, 5.4)

	func fx(_was: String, _d: Array) -> void:
		t = 0.0
		if not hoert():
			return
		ton("klopf", welt(PFANNE), 0.0, 0.8)
		sagen("Tief einatmen.", WO + Vector3(0, 5.0, 0), 1.6)
		spaeter(1.6, func():
			ton("zisch", welt(PFANNE), 4.0, 0.7)
			ton("z_grollen", welt(WO), 0.0, 1.4))
		for i in 12:
			spaeter(3.6 + i * 0.27, func(): ton("pop", welt(PFANNE), -4.0, 1.0 + 0.09 * (i * 5 % 7)))
		spaeter(5.2, func(): sagen("Popcorn! Nimm dir. Es liegt ja schon überall.", WO + Vector3(0, 5.0, 0), 5.0))

	func target() -> Array:
		return ["tipp"] if t < 0.0 and (schaut(welt(PFANNE + Vector3(0, 0.9, 0)), 3.6, 0.6) or schaut(welt(Vector3(-2.7, 0.6, -1.6)), 3.0, 0.75)) else []

	func prompt(_t: Array) -> String:
		return "[E] Mais in die Pfanne legen"

	func use(_t: Array) -> void:
		will("tipp")


## Ein Klavier zum Drüberlaufen. Jede Taste klingt, und mit [E] spielt es das Lied der Zone vor.
class Klavier extends "res://ecken_neu.gd":
	const WL := preload("res://waldlieder.gd")
	const WO := Vector3(0, 0, 0.6)
	const WEISS := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21]
	const ZIEL := 8
	var taste := {}            # Halbton -> Node3D
	var ruhe := {}             # Halbton -> Höhe
	var druck := {}            # Halbton -> 0 bis 1
	var auf := {}              # Spieler -> Halbton, auf dem er steht
	var gespielt := {}
	var deckel: Node3D
	var lied: Array = []
	var t := -1.0
	var i_ton := 0

	func bauen() -> void:
		teil("Rand1")
		teil("KlavierKoerper", WO)
		deckel = teil("KlavierDeckel", WO + Vector3(0, 2.82, 3.2))
		kiste(Vector3(11.2, 2.8, 1.5), WO + Vector3(0, 1.4, 2.6))
		kiste(Vector3(10.6, 0.34, 3.5), WO + Vector3(0, 0.13, 0))
		taste = {}
		ruhe = {}
		druck = {}
		for k in WEISS.size():
			_taste(WEISS[k], teil("KlavierTaste", WO + Vector3(4.8 - 0.8 * k, 0.2, 0)))
			if k < WEISS.size() - 1 and WEISS[k + 1] - WEISS[k] == 2:
				_taste(WEISS[k] + 1, teil("KlavierTasteS", WO + Vector3(4.4 - 0.8 * k, 0.38, 0.75)))
		gespielt = {}

	func _taste(h: int, n: Node3D) -> void:
		taste[h] = n
		ruhe[h] = n.position.y
		druck[h] = 0.0

	func _spielen(h: int) -> void:
		druck[h] = 1.0
		note(h, taste[h].position + Vector3(0, 0.6, 0), 0.0)
		ton("pluck", welt(taste[h].position), -10.0, pow(2.0, h / 12.0) * 0.6)
		funken(taste[h].position + Vector3(0, 0.3, 0), BUNT[h % BUNT.size()], 4)

	func nah(delta: float) -> void:
		var steht := {}
		for p in main.players_node.get_children():
			var l := hier(p.global_position) - WO
			if absf(l.x) > 5.2 or absf(l.z) > 1.8 or l.y > 0.75:
				auf.erase(p.name)
				continue
			var h: int = WEISS[clampi(roundi((4.8 - l.x) / 0.8), 0, WEISS.size() - 1)]
			steht[h] = true
			if auf.get(p.name, -1) != h:
				auf[p.name] = h
				_spielen(h)
				if p == main.local_player and t < 0.0:
					gespielt[h] = true
					if gespielt.size() == ZIEL:
						will("tipp")
		if t >= 0.0:
			t += delta
			while i_ton < lied.size() and t >= float(lied[i_ton][0]):
				_spielen(lied[i_ton][1])
				i_ton += 1
			if i_ton >= lied.size() and t > float(lied[-1][0]) + 1.5:
				t = -1.0
				sagen("Und jetzt du. Mit den Füßen.", WO + Vector3(0, 4.2, 2.6), 4.0)
		var summe := 0.0
		for h in druck:
			druck[h] = maxf(1.0 if steht.has(h) else 0.0, float(druck[h]) - delta * 3.0)
			summe = maxf(summe, druck[h])
			taste[h].position.y = ruhe[h] - 0.07 * float(druck[h])
		deckel.rotation.x = lerpf(deckel.rotation.x, 0.45 * summe, minf(1.0, delta * 9.0))

	func bitte(s: int, was: String, _i: int) -> void:
		if was == "vor" and darf(s, 10.0, 800) and Time.get_ticks_msec() > int(ms.get("zu", 0)):
			_laden()
			ms["zu"] = Time.get_ticks_msec() + int(float(lied[-1][0]) * 1000.0) + 2000
			alle("vor")
		elif was == "tipp" and darf(s, 10.0, 800):
			alle("bravo")
			sp.fertig(z, s, 1.6)

	func _laden() -> void:
		lied = []
		var a: PackedInt32Array = WL.noten(zone())
		for i in a.size() / 3:
			if a[i * 3] < WL.BS.META:
				var h := a[i * 3] - 60
				while h > 21:
					h -= 12
				while h < 0:
					h += 12
				lied.append([a[i * 3 + 1] / 1000.0, h])
		lied.sort_custom(func(p, q): return p[0] < q[0])

	func fx(was: String, _d: Array) -> void:
		if not hoert():
			return
		if was == "vor":
			_laden()
			t = 0.0
			i_ton = 0
		else:
			bravo(WO + Vector3(0, 3.2, 2.0))
			sagen("Du hast Musik in den Füßen!", WO + Vector3(0, 4.2, 2.6), 4.0)

	func target() -> Array:
		return ["vor"] if t < 0.0 and schaut(welt(WO + Vector3(0, 1.7, 1.9)), 5.5, 0.6) else []

	func prompt(_t: Array) -> String:
		return "[E] Klavier vorspielen lassen"

	func use(_t: Array) -> void:
		will("vor")
