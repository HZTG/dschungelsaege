extends RefCounted
## Update 171: Vertauschter Tag. Affen verkaufen Holz, Opa tanzt auf einer Baumscheibe, und zwei Bäume laufen mit Äxten herum.
## Ihre Äxte sind weiche Blatt-Kissen: Es macht Plopp, man hüpft ein Stück zur Seite, und der Baum merkt, dass man gar kein Holz ist.
## Ziel: einmal Holz kaufen, einmal mit Opa tanzen, einmal gehackt werden. (grossmomente.gd plant, grossmoment.gd Grundklasse)


class Tausch extends "res://grossmoment.gd":
	const HGLB := "res://models/himmel.glb"
	const STAND := Vector3(-3.3, 0, 1.9)
	const BUEHNE := Vector3(3.3, 0, 1.6)
	const SCHILD := Vector3(0, 0, 3.4)
	const FELD := Rect2(-5.2, -5.8, 10.4, 5.0)     # hier laufen die Bäume (x, z)
	const RUF := ["Holz! Frisches Holz! Selbst geklaut!", "Nur heute! Fast ohne Bisse!", "Wer kauft, bekommt ein Uh-uh-ah gratis!", "Beste Ware! Fragt nicht, woher!"]
	const NANU := ["Nanu? Du bist ja gar kein Holz!", "Komisch. Der fällt nicht um.", "Baum fällt! Ach nein, doch nicht.", "Entschuldigung. Du standest da so gerade."]
	const OPA := ["Links, rechts, und die Knie sind egal!", "Heute darf ich das!", "Das habe ich sechzig Jahre nicht gemacht!", "Kommt schon, ihr Holzköpfe, tanzt mit!"]
	const LIED := [0, 4, 7, 4, 9, 7, 4, 0, 2, 5, 7, 5, 11, 7, 5, 2, 0, 4, 7, 12, 9, 12, 7, 4, 5, 4, 2, 11, 12, 7, 0, 0]
	var affen: Array = []
	const Figuren := preload("res://figuren.gd")
	var opa: Node3D
	var glied := {}
	var baeume: Array = []       # {n: Knoten, r: Rumpf, b: Beine, a: Arme, auf, zu, p, ry, hieb: Sekunden, pause}
	var ton_t := 0.0
	var ton_i := 0
	var rede := 2.0
	var satz := 0
	var ms := {}
	var gekauft := {}

	## [Holz gekauft, mit Opa getanzt, gehackt worden]
	func anfang() -> Array:
		return [0, 0, 0]

	func ht(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
		var mi := modell(HGLB, mesh, pos, ry, eltern)
		mi.material_override = main.zonen.blick_stoff
		return mi

	func bauen() -> void:
		ht("TauschStand", STAND, 0.25)
		kiste(Vector3(2.8, 1.2, 0.7), STAND + Vector3(-0.17, 0.6, -0.68), null, Vector3(0, 0.25, 0))
		_schild("HOLZ\nganz frisch geklaut", STAND + Vector3(-0.21, 2.2, -0.84), 0.25, 40)
		ht("KopfSchild", SCHILD)
		_schild("HEUTE IST ALLES\nANDERSRUM", SCHILD + Vector3(0, 1.2, -0.15), 0.0, 44).rotation.z = PI
		ht("TanzBoden", BUEHNE)
		rohr(1.32, 0.28, BUEHNE)
		affen = []
		for i in 2:
			affen.append(Figuren.bauen(main, node, "affe", STAND + Vector3(-0.55 + 1.1 * i, 0, 0.0), 0.25))
		opa = gelenk(BUEHNE + Vector3(0, 0.28, 0))
		glied = {}
		for t in ["OpaRumpf", "OpaKopf", "OpaArmL", "OpaArmR", "OpaBeinL", "OpaBeinR"]:  # derselbe Opa wie am Anfang (anfang.gd)
			glied[t] = Figuren._teil(main, opa, main.anfang.GLB, t)
		if main.geschichten.opa:
			main.geschichten.opa.visible = false     # zwei Opas gibt es auch heute nicht
		baeume = []
		for i in 2:
			var b := {"n": gelenk(Vector3(-2.2 + 4.4 * i, 0, -2.6)), "b": [], "a": [], "ry": 0.0, "hieb": -1.0, "pause": 5.0 + 3.0 * i, "w": 0.0}
			b.n.scale = Vector3.ONE * (0.62 - 0.06 * i)
			b["r"] = gelenk(Vector3(0, 0.72, 0), b.n)
			teil("WbKoerper", Vector3.ZERO, 0.0, b.r)
			teil("WbKrone", Vector3.ZERO, 0.0, b.r)
			b["auf"] = teil("WbAugen", Vector3.ZERO, 0.0, b.r)
			b["zu"] = teil("WbAugenZu", Vector3.ZERO, 0.0, b.r)
			for q in [-1.0, 1.0]:
				b.b.append(teil("WbBein", Vector3(0.3 * q, 0.74, 0), 0.0, b.n))
				b.a.append(teil("WbArm", Vector3(0.5 * q, 2.0, 0), 0.0, b.r))
			ht("BlattAxt", Vector3(0, -1.3, -0.25), 0.0, b.a[1]).rotation = Vector3(-0.95, 0, 0)
			baeume.append(b)

	func _schild(text: String, pos: Vector3, ry: float, gr: int) -> Label3D:
		var l: Label3D = main.draussen.schild(text, node, pos, gr, Color(0.26, 0.14, 0.06), PI + ry)
		l.line_spacing = -8.0
		l.double_sided = false
		return l

	func weg_damit() -> void:
		if main.geschichten.opa:
			main.geschichten.opa.visible = true

	func nah(delta: float) -> void:
		for i in 2:
			var a: Dictionary = affen[i]
			var w := 0.5 + 0.5 * sin(uhr * (5.0 + i) + i * 2.0)
			a.arm_r.rotation = Vector3(1.4 + 1.3 * w, 0, 0.2)
			a.arm_l.rotation = Vector3(0.9, 0, -0.15)
			a.k.position.y = 0.06 * absf(sin(uhr * 5.0 + i))
			a.kopf.rotation.y = 0.35 * sin(uhr * 1.1 + i * 3.0)
		opa.position = BUEHNE + Vector3(0.35 * sin(uhr * 2.4), 0.28 + 0.16 * absf(sin(uhr * 4.8)), 0)
		opa.rotation = Vector3(0, 0.5 * sin(uhr * 2.4) + (TAU * smoothstep(0.0, 0.18, fmod(uhr, 6.0) / 6.0)), 0.13 * sin(uhr * 4.8))
		var takt := sin(uhr * 4.8)
		glied.OpaBeinL.rotation.x = 0.55 * maxf(0.0, takt)
		glied.OpaBeinR.rotation.x = 0.55 * maxf(0.0, -takt)
		glied.OpaArmL.rotation = Vector3(2.3 + 0.6 * takt, 0, -0.25)
		glied.OpaArmR.rotation = Vector3(2.3 - 0.6 * takt, 0, 0.25)
		glied.OpaKopf.rotation.z = 0.15 * takt
		if nah_genug(38.0):
			ton_t -= delta
			if ton_t <= 0.0:
				ton_t = 0.21
				ton_i = (ton_i + 1) % LIED.size()
				ton("marimba", welt(BUEHNE + Vector3(0, 1, 0)), -5.0, pow(2.0, LIED[ton_i] / 12.0))
				if ton_i % 2 == 0:
					ton("kontrabass", welt(BUEHNE), -8.0, 1.0 if ton_i % 4 == 0 else 1.5)
			rede -= delta
			if rede <= 0.0:
				rede = 6.5
				satz += 1
				if satz % 2 == 0:
					sagen(OPA[(satz / 2) % 4], BUEHNE + Vector3(0, 2.9, 0), 4.0)
				else:
					sagen(RUF[(satz / 2) % 4], STAND + Vector3(0, 3.2, 0), 4.0)
		for i in 2:
			_baum(i, delta)

	func _baum(i: int, delta: float) -> void:
		var b: Dictionary = baeume[i]
		var n: Node3D = b.n
		b.pause = maxf(0.0, b.pause - delta)
		var ziel_ := Vector3(-2.2 + 4.4 * i + 1.6 * sin(uhr * 0.4 + i), 0, -2.8 + 1.4 * cos(uhr * 0.33 + i * 2.0))
		var opfer: Node3D = null
		var weit := 9.0
		for p in main.players_node.get_children():
			var l := hier(p.global_position)
			if b.pause <= 0.0 and FELD.grow(1.6).has_point(Vector2(l.x, l.z)) and l.distance_to(n.position) < weit and absf(l.y) < 1.5:
				weit = l.distance_to(n.position)
				opfer = p
		if opfer:
			ziel_ = hier(opfer.global_position)
		var v := ziel_ - n.position
		v.y = 0.0
		var geht := false
		if b.hieb < 0.0:
			var halt := 1.75 if opfer else 0.2
			if v.length() > halt:
				geht = true
				var neu: Vector3 = n.position + v.normalized() * minf(v.length() - halt, delta * (1.5 if opfer else 0.8))
				neu.x = clampf(neu.x, FELD.position.x, FELD.end.x)
				neu.z = clampf(neu.z, FELD.position.y, FELD.end.y)
				if neu.distance_to(baeume[1 - i].n.position) > 1.7 or neu.distance_to(baeume[1 - i].n.position) > n.position.distance_to(baeume[1 - i].n.position):
					n.position = neu
			if v.length() > 0.3:
				b.ry = lerp_angle(b.ry, blick_ry(v), minf(1.0, delta * 4.0))
			if opfer and v.length() < 2.2:
				b.hieb = 0.0
				ton("tuer", n.global_position + Vector3(0, 1.5, 0), -10.0, 1.2)
		b.w += delta * (7.0 if geht else 0.0)
		var s := sin(b.w) if geht else 0.0
		b.b[0].rotation.x = s * 0.7
		b.b[1].rotation.x = -s * 0.7
		n.rotation = Vector3(0, b.ry, s * 0.07)
		var arm := 0.7 - s * 0.3
		if b.hieb >= 0.0:
			var vor: float = b.hieb
			b.hieb += delta
			arm = lerpf(0.7, 2.9, smoothstep(0.0, 0.9, b.hieb)) if b.hieb < 1.0 else lerpf(2.9, 0.9, clampf((b.hieb - 1.0) / 0.16, 0.0, 1.0))
			if vor < 1.14 and b.hieb >= 1.14:
				_plopp(i)
			if b.hieb > 1.9:
				b.hieb = -1.0
				b.pause = 7.0
		b.a[1].rotation = Vector3(arm, 0, 0.12)
		b.a[0].rotation = Vector3(s * 0.5, 0, -0.25)
		b.auf.visible = fmod(uhr + i * 1.7, 4.1) > 0.16
		b.zu.visible = not b.auf.visible

	## Das Blatt-Kissen landet. Wer davor steht, hüpft zur Seite (nur der eigene Spieler), sonst passiert nichts.
	func _plopp(i: int) -> void:
		var n: Node3D = baeume[i].n
		var o := n.global_position + node.global_basis * (Basis(Vector3.UP, baeume[i].ry) * Vector3(0, 0, -1.7))
		ton("slap", o, -2.0, 0.7)
		main.chips(o + Vector3(0, 1.2, 0), Color(0.45, 0.75, 0.3), 16)
		var lp = main.local_player
		if lp and main._flat(lp.global_position).distance_to(main._flat(o)) < 1.7 and absf(lp.global_position.y) < 2.0:
			lp.velocity.y = 4.2
			lp.push = main._flat(lp.global_position - n.global_position).normalized() * 5.0
			ton("boing", o)
			will("hack", i)

	func bitte(s: int, was: String, i: int) -> void:
		var o: Vector3 = {"kauf": STAND, "tanz": BUEHNE}.get(was, Vector3(0, 0, -2.5))
		if not was in ["kauf", "tanz", "hack"] or not bei(s, welt(o), 11.0 if was == "hack" else 5.0) or Time.get_ticks_msec() - int(ms.get([s, was], -9999)) < 900:
			return
		ms[[s, was]] = Time.get_ticks_msec()
		var nr: int = ["kauf", "tanz", "hack"].find(was)
		st()[nr] = int(st()[nr]) + 1
		match was:
			"kauf":
				gekauft[s] = int(gekauft.get(s, 0)) + 1
				if gekauft[s] <= 3:
					main._server_spawn_drop(welt(STAND + Vector3(-0.35, 0, -1.9)), "holz", main.zone_value(int(main.unlocked_zone)), int(main.unlocked_zone))
				alle("kauf", [mini(gekauft[s], 4)])
			"tanz":
				for k in main.EMOTES.size():
					if main.EMOTES[k][1] == "tanz":
						main.emote_fx.rpc(s, k)
				alle("tanz")
			"hack":
				alle("hack", [clampi(i, 0, 1), randi() % 4])
		sende()
		if int(st()[0]) > 0 and int(st()[1]) > 0 and int(st()[2]) > 0:
			geschafft()

	func fx(was: String, d: Array) -> void:
		rede = 6.0
		match was:
			"kauf":
				ton("quiek", welt(STAND), 0.0, 1.2)
				ton("holzblock", welt(STAND), 0.0)
				sagen("Uh uh ah! Ein Stamm für dich. Kostet nichts, war ja auch geklaut." if int(d[0]) < 4 else "Ausverkauft! Der Rest ist für die Affen.", STAND + Vector3(0, 3.2, 0), 4.0)
			"tanz":
				ton("huhu", welt(BUEHNE), 0.0, 0.8)
				sagen("Juhu! So ist es richtig!", BUEHNE + Vector3(0, 2.9, 0), 4.0)
				funken(BUEHNE + Vector3(0, 1.4, 0), Color(1.0, 0.75, 0.4), 20)
			"hack":
				sagen(NANU[clampi(int(d[1]), 0, 3)], baeume[int(d[0])].n.position + Vector3(0, 4.1, 0), 4.0)

	func target() -> Array:
		if schaut(welt(STAND + Vector3(0, 1.1, -0.8)), 3.4, 0.7):
			return ["kauf"]
		return ["tanz"] if schaut(welt(BUEHNE + Vector3(0, 1.3, 0)), 3.6, 0.7) else []

	func prompt(t: Array) -> String:
		return "[E] Den Affen Holz abkaufen" if t[0] == "kauf" else "[E] Mit Opa tanzen"

	func use(t: Array) -> void:
		will(t[0])

	func ziel() -> Array:
		if int(st()[0]) == 0:
			return ["Kauf den Affen einen Stamm ab.", welt(STAND)]
		if int(st()[1]) == 0:
			return ["Tanz eine Runde mit Opa.", welt(BUEHNE)]
		return ["Stell dich vor einen Baum und warte ab.", welt(Vector3(0, 0, -2.5))] if int(st()[2]) == 0 else ["", mitte()]
