extends RefCounted
## Update 171: Versunkenes Dorf. Ein Bergsee auf einem Hügel. In der Trockenzeit (klima.gd, zwei Spieltage) sinkt das Wasser,
## und man geht zwischen den Häusern herum. In der Regenzeit steigt es wieder, nur die Turmspitze schaut heraus.
## Fünf Erinnerungen liegen in den Häusern. Sind alle beim Bürgermeister (ein Wels im Brunnen), gehen im Dorf die Lichter an, für immer.
## Runde 216: Im vollen See hängt tief unten eine zweite Glocke. Wer sie an der Boje dreimal läutet, weckt Ottokar (prog.verb.otto = wie oft).
## Dazu in jeder Trockenzeit drei neue Muscheln. x() = Trockenzeit * 8 + geöffnete Muscheln, prog.verb.d = gefundene Erinnerungen


class Dorf extends "res://verb_ding.gd":
	const VOLL := 3.0
	const LEER := 0.13
	const HAUS_R := 6.0
	const HAUS := [62.0, 118.0, 242.0, 298.0]      # Winkel wie in art/verborgen.py, die Haustür zeigt zum Brunnen
	## [Haus (4 = Turm), seitlich, nach außen, Höhe, Name, Satz]
	const DINGE := [
		[0, 0.95, 0.85, 0.72, "Fischform", "In dieser Form hat der Bäcker Fischbrot gebacken. Heute wohnt ein echter Fisch darin."],
		[1, -0.9, 0.8, 0.72, "Taschenuhr", "Sie steht auf Viertel nach drei. Da kam das Wasser. Ganz langsam, alle haben noch gemütlich gepackt."],
		[2, 0.95, 0.7, 0.72, "Schulheft", "Hundertmal steht da: Ich soll im Unterricht nicht angeln."],
		[3, -0.95, 0.85, 0.72, "Puppe", "Sie hat Seegras als Haare. Das steht ihr gut."],
		[4, 0.55, 0.55, 0.3, "Ortsschild", "Darauf steht: Untertal. Bitte langsam schwimmen."]]
	const MUSCHEL := [[20, 5.4], [35, 3.0], [90, 3.1], [90, 6.9], [148, 3.2], [148, 6.6], [212, 3.2], [212, 6.6], [270, 3.1], [270, 6.9], [330, 3.0], [340, 5.6]]
	const WELS := ["Guten Tag! Ich bin der Bürgermeister. Bitte nicht streicheln.", "Früher wohnten hier Leute. Dann wollten sie einen See. Den haben sie bekommen.", "Ich habe die Wahl gewonnen. Mit einer Stimme. Meiner.",
		"Such in den Häusern! Ohne unsere alten Sachen ist es hier so still.", "Wenn die Regenzeit kommt, geht das Wasser wieder hoch. Endlich!"]
	const WELS_FERTIG := ["Alle Lichter an! Wie früher. Ich weine, aber das sieht man bei Fischen nicht.", "Du bist jetzt Ehrenfisch.", "Abends läute ich die Glocke. Mit dem Schwanz."]
	const SEIL := Vector3(0, 1.2, 6.1)
	var wasser: MeshInstance3D
	var grund: CollisionShape3D
	var pegel := VOLL
	var kahn: Node3D
	var wels: Node3D
	var glocke: Node3D
	var funde: Array = []
	var am_brunnen: Array = []
	var muscheln: Array = []
	var fenster_an: MeshInstance3D
	var schimmer: MeshInstance3D
	var warm: Array = []
	var schwung := 0.0
	var redet := 0.0
	var n_ := 0
	var gemeldet := false
	var welle := false
	# Runde 216: im vollen See hängt an der Boje ein Seil, und tief unten eine zweite Glocke. Dreimal läuten weckt Ottokar.
	const OTTO := 42.0             # so lange bleibt er wach
	const BOJE_N := 3
	const GAEHN := ["Uaaah. Wer läutet denn da? Ist schon wieder Montag?", "Wie lange habe ich geschlafen? Zweihundert Jahre? Dann noch fünf Minuten.", "Oh, Besuch! Nicht erschrecken. Ich bin Ottokar. Ich esse nur Algen. Und einmal einen Hut.", "Pssst. Der Bürgermeister darf nicht wissen, dass ich hier keine Miete zahle."]
	const KRAUL := ["Ha... ha... HATSCHIIII!", "Nicht an der Nase! Da bin ich ki... ki... TSCHIII!", "Oh, das tut gut. Weiter lin... HATSCHI!"]
	var boje: Node3D
	var otto: Node3D
	var otto_kopf: Node3D
	var buckel: Node3D
	var otto_t := 99.0
	var bim := 0.0
	var nies := 9.0
	var laeuten := 0               # Host
	var laeut_ms := -99999         # Host
	var wach_ms := -99999          # Host
	var nase_ms := -99999          # Host

	static func ort_im(h: int, seite: float, aussen: float, y: float) -> Vector3:
		var w: float = 180.0 if h == 4 else HAUS[h]
		var a := deg_to_rad(w)
		return P(w, HAUS_R + aussen, y) + Vector3(cos(a), 0, sin(a)) * seite

	func trocken() -> bool:
		return main.draussen.klima.zeit() == "trocken"

	func periode() -> int:
		return int(main.draussen.klima.tage()) / 4

	func bits() -> int:
		return x() % 8 if x() / 8 == periode() else 0

	func bauen() -> void:
		koerper(teil("DorfBecken"))
		koerper(teil("DorfHaeuser"))
		teil("DorfKram")
		pegel = LEER if trocken() else VOLL
		wasser = teil("DorfWasser")
		wasser.material_override = main.water_mat(0.02).duplicate()
		wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var c := CylinderShape3D.new()  # im vollen See steht man bis zur Brust im Wasser, tiefer geht es nicht
		c.radius = 12.0
		c.height = 0.4
		grund = form(c, Vector3(0, VOLL - 1.15, 0))
		kahn = teil("Kahn")
		wels = teil("Wels")
		glocke = gelenk(P(180, HAUS_R, 4.55))
		teil("DorfGlocke", Vector3.ZERO, 0.0, glocke)
		funde = []
		am_brunnen = []
		for i in 5:
			var dd: Array = DINGE[i]
			funde.append(teil("DFund%d" % i, ort_im(dd[0], dd[1], dd[2], dd[3]), 0.7 * i))
			var a := 100.0 + 40.0 * i
			am_brunnen.append(teil("DFund%d" % i, P(a, 1.62, 0.92), -deg_to_rad(a)))
		muscheln = []
		for i in 3:
			muscheln.append([teil("Muschel"), teil("MuschelOben"), -1])
		fenster_an = teil("DorfFenster")
		schimmer = teil("DorfSchimmer")
		warm = []
		for i in 4:
			warm.append(licht(ort_im(i, 0, 0, 1.6), Color(1.0, 0.72, 0.38), 6.0, 1.8, true))
		staub(P(30, 6.0, 0.4), Color(0.75, 0.95, 1.0), 10, 3.5, Vector3(0, 0.5, 0), 5.0, 0.07, 0.0)
		var l: Label3D = sp.d.schild("BERGSEE\nBei Trockenheit bitte\nFüße abputzen", node, P(16, 12.75, 4.92) + Vector3(0, 0, -0.09), 34, Color(0.26, 0.14, 0.06), PI)
		l.line_spacing = -8.0
		l.double_sided = false
		boje = gelenk(P(90, 8.2, VOLL))
		_m("se_boje", Vector3.ZERO, boje)
		otto = gelenk(P(270, 1.5, -9.0))
		_m("se_hals", Vector3.ZERO, otto)
		otto_kopf = gelenk(Vector3(0, 4.4, -0.9), otto)
		_m("se_kopf", Vector3.ZERO, otto_kopf)
		buckel = gelenk(Vector3(0.4, 0, 3.6), otto)
		buckel.rotation.y = 1.5
		_m("se_buckel", Vector3.ZERO, buckel)
		zeigen()

	func _m(nm: String, p: Vector3, eltern: Node3D) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = preload("res://modelle216.gd").netz(nm)
		mi.material_override = main.zonen.blick_stoff
		mi.position = p
		mi.visibility_range_end = 200.0
		eltern.add_child(mi)

	func ottos() -> int:
		return int(main.prog.get("verb", {}).get("otto", 0))

	func otto_wach() -> bool:
		return otto_t < OTTO

	## Er taucht auf, schaut sich um und sinkt nach einer Weile schnarchend zurück
	func _otto(delta: float) -> void:
		otto_t += delta
		bim = maxf(0.0, bim - delta * 0.6)
		nies += delta
		boje.visible = pegel > 2.6
		boje.position.y = pegel + 0.06 * sin(uhr * 1.3)
		boje.rotation = Vector3(0.06 * sin(uhr * 1.1), 0, 0.07 * sin(uhr * 0.9) + 0.35 * bim * sin(uhr * 11.0))
		var auf := 0.0 if pegel < 2.2 else smoothstep(0.0, 3.5, otto_t) * (1.0 - smoothstep(OTTO - 5.0, OTTO, otto_t))
		otto.visible = auf > 0.0
		if not otto.visible:
			return
		otto.position.y = lerpf(-7.5, pegel - 1.6, auf) + 0.12 * sin(uhr * 1.2)
		var l := ich()
		var zu := l - otto.position
		otto.rotation.y = lerp_angle(otto.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 1.2))
		var hol := smoothstep(0.0, 1.2, nies) * (1.0 - smoothstep(1.2, 1.35, nies))
		var tschi := smoothstep(1.2, 1.35, nies) * (1.0 - smoothstep(1.5, 2.6, nies))
		otto_kopf.rotation.x = 0.1 * sin(uhr * 0.9) + 0.55 * hol - 0.75 * tschi - 0.25
		otto_kopf.rotation.z = 0.08 * sin(uhr * 0.7)
		buckel.position.y = 1.0 + 0.35 * sin(uhr * 1.1 + 1.0)

	func platz(i: int) -> Array:
		var r := RandomNumberGenerator.new()
		r.seed = periode() * 77 + 5
		var a := range(MUSCHEL.size())
		for k in 3:
			var j := r.randi_range(k, a.size() - 1)
			var h: int = a[k]
			a[k] = a[j]
			a[j] = h
		return MUSCHEL[a[i]]

	func zeigen() -> void:
		var alle_da: bool = sp.liste("d").size() >= 5
		for i in 5:
			var da: bool = sp.hat("d", i)
			funde[i].visible = not da
			am_brunnen[i].visible = da
		fenster_an.visible = alle_da
		schimmer.visible = alle_da and pegel > 2.0
		for l in warm:
			l.visible = alle_da and pegel < 2.0
		for i in 3:
			var m: Array = muscheln[i]
			var p := periode()
			if m[2] != p:
				m[2] = p
				var o := platz(i)
				for k in 2:
					m[k].position = P(o[0], o[1], 0.26) + (Vector3(0, 0.06, 0) if k == 1 else Vector3.ZERO)
					m[k].rotation.y = -deg_to_rad(o[0])
					m[k].scale = Vector3.ONE * 1.25
			m[1].rotation.x = -1.0 if bits() & (1 << i) else -0.12

	func nah(delta: float) -> void:
		var ziel := LEER if trocken() else VOLL
		pegel = move_toward(pegel, ziel, delta * 0.07)
		wasser.position.y = pegel
		schimmer.position.y = pegel + 0.04
		grund.disabled = ziel < 1.0 or pegel < VOLL - 0.3
		kahn.position = P(62, 9.9, maxf(pegel - 0.05, 1.72)) + Vector3(0, 0.05 * sin(uhr * 1.1) if pegel > 1.8 else 0.0, 0)
		kahn.rotation = Vector3(0, 0.5, 0.04 * sin(uhr * 0.9)) if pegel > 1.8 else Vector3(0.0, 0.5, -0.32)
		redet = maxf(0.0, redet - delta)
		_otto(delta)
		schwung = maxf(0.0, schwung - delta * 0.35)
		glocke.rotation.x = sin(uhr * 5.0) * 0.6 * schwung
		var l := ich()
		var weit := Vector2(l.x, l.z).length()
		var wach_ := weit < 6.5 and pegel < 1.0
		wels.position.y = lerpf(wels.position.y, (0.42 + 0.05 * sin(uhr * 1.7)) if wach_ or redet > 0.0 else -0.45, minf(1.0, delta * 3.0))
		if weit > 1.0:
			wels.rotation.y = lerp_angle(wels.rotation.y, atan2(-l.x, -l.z), minf(1.0, delta * 3.0))
		if weit < 8.0 and l.y < 1.5 and pegel < 0.6 and not gemeldet:
			gemeldet = true
			will("drin")
		elif weit > 14.0:
			gemeldet = false
		if ziel > 1.0 and pegel > 1.2 and weit < 11.0 and l.y < minf(pegel, 2.6) - 1.1 and not welle:  # auch wer unten im vollen See wieder ins Spiel kommt
			welle = true  # das Wasser steigt: sanft ans Ufer
			main.notify_local("Das Wasser steigt wieder. Eine kleine Welle trägt dich ans Ufer.")
			ton("spritz", welt(l), 0.0, 0.7)
			sp.reisen(z, welt(P(0, 14.0, 3.2)), mitte())
		elif weit > 12.0:
			welle = false

	func bitte(s: int, was: String, i: int) -> void:
		if not bei(s, mitte(), 14.0):
			return
		if was == "drin":
			sp.fertig(z, s)
			return
		if was == "schau":
			alle("schau", [i % 3])
			return
		if was == "boje" and not trocken():   # beim Host steht der Pegel still, wenn er nicht am See ist
			var t := Time.get_ticks_msec()
			if t - laeut_ms < 700 or t - wach_ms < OTTO * 1000.0:
				return
			laeuten = laeuten + 1 if t - laeut_ms < 20000 else 1
			laeut_ms = t
			alle("boje", [laeuten])
			if laeuten >= BOJE_N:
				laeuten = 0
				wach_ms = t
				var vd: Dictionary = main.prog.get_or_add("verb", {})
				vd["otto"] = ottos() + 1
				main.sync_prog.rpc(main.prog)
				alle("otto", [ottos()])
				if ottos() == 1:
					main._send_team(0, "%s hat tief im Bergsee jemanden geweckt! Er heißt Ottokar und hat eine Ente auf dem Kopf." % main._pname(s))
			return
		if was == "nase":
			var t := Time.get_ticks_msec()
			if t - wach_ms < OTTO * 1000.0 - 6000.0 and t - nase_ms > 4000:
				nase_ms = t
				alle("nase", [randi() % KRAUL.size()])
				for p in dabei(18.0):
					if main.funktionen.heute_frei(p.peer_id, "ottokar", 1):
						main.funktionen.heute_plus(p.peer_id, "ottokar")
						var g: float = main.funktionen.preis(5.0)
						main.money += g
						main._give(p.peer_id, "fisch", 2)
						main._tell(p.peer_id, "Ottokar hat zwei Fische ausgeniest. Einer schaut beleidigt.  +%s Geld" % main.fmt(g))
			return
		if not trocken():
			return
		match was:
			"fund":
				if i < 0 or i >= 5 or sp.hat("d", i):
					return
				sp.daten().d.append(i)
				var voll: bool = sp.liste("d").size() >= 5
				var m: float = sp.geld(40.0 if voll else 6.0)
				if voll:
					for p in dabei(20.0):
						main._give(p.peer_id, "juwel", 1)
				main._send_team(0, "%s hat im versunkenen Dorf etwas gefunden: %s. %d von 5. +%s Geld" % [main._pname(s), DINGE[i][4], sp.liste("d").size(), main.fmt(m)])
				alle("fund", [i, voll])
			"muschel":
				if i < 0 or i > 2 or bits() & (1 << i):
					return
				merke(periode() * 8 + (bits() | (1 << i)))
				var m2: float = sp.geld(5.0)
				main._send_team(0, "")
				main._tell(s, "In der Muschel liegt eine Perle! +%s Geld" % main.fmt(m2))
				alle("muschel", [i])
			"wels":
				n_ += 1
				alle("wels", [n_ - 1])
			"glocke":
				alle("glocke")

	func fx(was: String, d: Array) -> void:
		match was:
			"boje":
				bim = 1.0
				var k := clampi(int(d[0]), 1, BOJE_N)
				ton("glocke", welt(Vector3(0, 0.5, 0)), 3.0, 0.8 - 0.12 * k)
				ton("blubber", welt(boje.position), 0.0, 0.8)
				funken(boje.position + Vector3(0, 0.2, 0), Color(0.75, 0.95, 1.0), 10)
				sagen(["Tief unten macht es Boooong.", "Boooong. Da unten hat sich etwas bewegt.", "BOOOONG. Oh."][k - 1], boje.position + Vector3(0, 2.0, 0), 3.0)
			"otto":
				otto_t = -1.2
				spaeter(1.2, func():
					ton("spritz", welt(Vector3(0, pegel, 0)), 6.0, 0.5)
					ton("rumpel", welt(Vector3(0, pegel, 0)), 2.0, 0.7)
					for i in 5:
						funken(P(72 * i, 2.4, pegel + 0.3), Color(0.8, 0.95, 1.0), 16))
				spaeter(4.8, func():
					ton("sz_wal", otto_kopf.global_position, 6.0, 0.6)
					sagen(GAEHN[(int(d[0]) - 1) % GAEHN.size()], otto.position + Vector3(0, 7.6, 0), 6.0))
				spaeter(OTTO - 3.0, func():
					sagen("So. Gute Nacht. Und lasst die Ente, wo sie ist.", otto.position + Vector3(0, 7.4, 0), 4.0)
					ton("sz_schnarch", otto_kopf.global_position, 3.0, 0.8))
			"nase":
				nies = 0.0
				sagen(KRAUL[int(d[0]) % KRAUL.size()], otto.position + Vector3(0, 7.6, 0), 3.0)
				ton("schluck", otto_kopf.global_position, 3.0, 0.6)
				spaeter(1.25, func():
					ton("spritz", otto_kopf.global_position, 8.0, 0.6)
					ton("ei_trompete", otto_kopf.global_position, 0.0, 0.7)
					var l := ich()
					for i in 4:
						funken(otto.position + Vector3(0, 4.4, 0) + (l - otto.position).normalized() * (2.0 + i), Color(0.8, 0.95, 1.0), 16)
					if Vector2(l.x, l.z).length() < 13.0:   # weich ans Ufer gepustet
						var lp = main.local_player
						var weg := (l - otto.position) * Vector3(1, 0, 1)
						lp.velocity.y = 6.5
						lp.push = node.global_basis * weg.normalized() * 9.0
						main.play_sfx("boing", lp.global_position, -4.0))
			"schau":
				sagen(["Tief unten siehst du ein Dach. Und noch eins!", "Da unten schwimmt ein Fisch durch ein Fenster.", "Wenn es lange trocken ist, sinkt der See."][clampi(int(d[0]), 0, 2)], P(0, 11.0, 4.6), 4.0)
				ton("platsch", welt(P(0, 9.0, 3.0)), -8.0, 1.2)
			"fund":
				var i := clampi(int(d[0]), 0, 4)
				var o := ort_im(DINGE[i][0], DINGE[i][1], DINGE[i][2], DINGE[i][3])
				sagen(DINGE[i][5], o + Vector3(0, 0.85, 0), 6.0)
				ton("perfekt", welt(o))
				funken(o, Color(1.0, 0.85, 0.4), 16)
				if d[1]:
					spaeter(2.0, func():
						schwung = 1.0
						redet = 8.0
						ton("bell", welt(glocke.position), 2.0)
						sagen("Hört ihr das? Untertal ist wieder zu Hause!", Vector3(0, 2.1, 0), 7.0)
						main.play_fanfare()
						for w in HAUS:
							funken(P(w, HAUS_R, 3.2), Color(1.0, 0.8, 0.4), 20))
			"muschel":
				var p := platz(clampi(int(d[0]), 0, 2))
				funken(P(p[0], p[1], 0.4), Color(0.95, 0.95, 1.0), 14)
				ton("stein", welt(P(p[0], p[1], 0.3)), -5.0, 1.0)
			"wels":
				var w: Array = WELS_FERTIG if sp.liste("d").size() >= 5 else WELS
				redet = 5.0
				sagen(w[int(d[0]) % w.size()], Vector3(0, 2.0, 0), 5.0)
				ton("kapi", welt(Vector3(0, 1, 0)), -9.0, 0.8)
			"glocke":
				schwung = 1.0
				ton("bell", welt(glocke.position), 3.0, 0.9)
				spaeter(1.2, func(): ton("bell", welt(glocke.position), 0.0, 0.9))
				spaeter(2.0, func():
					redet = 4.0
					sagen("Ruhe da drüben! Ich halte Mittagsschlaf!", Vector3(0, 2.0, 0), 4.0))

	func target() -> Array:
		var l := ich()
		var weit := Vector2(l.x, l.z).length()
		if weit > 15.0:
			return []
		if pegel > 2.6 and otto_wach() and otto_t > 3.5 and otto_t < OTTO - 6.0 and nies > 4.0 and schaut(welt(otto.position + Vector3(0, 3.4, 0)), 9.5, 0.8):
			return ["nase"]
		if pegel > 2.6 and not otto_wach() and schaut(welt(boje.position + Vector3(0, 0.5, 0)), 4.6, 0.72):
			return ["boje"]
		if pegel > 2.0:
			return ["schau"] if weit > 10.0 and schaut(welt(Vector3(l.x, 0, l.z).normalized() * (weit - 2.4) + Vector3(0, 3.0, 0)), 3.6, 0.7) else []
		if weit > 9.5:
			return []
		for i in 5:
			if not sp.hat("d", i) and schaut(funde[i].global_position + Vector3(0, 0.15, 0), 2.6, 0.86):
				return ["fund", i]
		for i in 3:
			if not bits() & (1 << i) and schaut(muscheln[i][0].global_position + Vector3(0, 0.15, 0), 2.4, 0.86):
				return ["muschel", i]
		if schaut(welt(SEIL), 2.4, 0.82):
			return ["glocke"]
		return ["wels"] if schaut(welt(Vector3(0, 1.0, 0)), 3.6, 0.8) else []

	func prompt(t: Array) -> String:
		match t[0]:
			"fund":
				return "[E] %s aufheben" % tr(DINGE[t[1]][4])
			"muschel":
				return "[E] Muschel öffnen"
			"glocke":
				return "[E] Die Glocke läuten"
			"schau":
				return "[E] In den See schauen"
			"boje":
				return "[E] Die Glocke tief im Wasser läuten"
			"nase":
				return "[E] Ottokar an der Nase kraulen"
		return "[E] Mit dem Bürgermeister reden"

	func use(t: Array) -> void:
		will(t[0], t[1] if t.size() > 1 else randi() % 3)

	func selbsttest() -> Array:
		var f := []
		var alt: String = main.draussen.klima.force
		if main.local_player:
			main.local_player.global_position = mitte() + Vector3(0, 0.4, 3.0)
			main.draussen.klima.force = "regen"
			bitte(1, "fund", 0)
			if not sp.liste("d").is_empty():
				f.append("verb dorf fund unter Wasser")
			pegel = VOLL
			for i in 3:
				laeut_ms = Time.get_ticks_msec() - 1000
				bitte(1, "boje", 0)
			bitte(1, "nase", 0)
			if ottos() != 1 or main.funktionen.heute_n(1, "ottokar") != 1:
				f.append("verb dorf Ottokar %d" % ottos())
			main.prog.verb.erase("otto")
			main.draussen.klima.force = "trocken"
			for i in 5:
				bitte(1, "fund", i)
			bitte(1, "fund", 0)
			bitte(1, "muschel", 1)
			bitte(1, "muschel", 1)
			if sp.liste("d").size() != 5 or bits() != 2:
				f.append("verb dorf funde %s %d" % [sp.liste("d"), bits()])
			zeigen()
			if not fenster_an.visible:
				f.append("verb dorf licht")
		main.draussen.klima.force = alt
		return f

	func bilder() -> Array:
		var stell := func(voll: bool, alle_da: bool) -> void:
			main.draussen.klima.force = "regen" if voll else "trocken"
			pegel = VOLL if voll else LEER
			sp.daten()["d"] = [0, 1, 2, 3, 4] if alle_da else []
		return [["dorf_otto", 0.45, P(200, 14.6, 3.1), Vector3(0, 5, 0), 0.06, func():
				stell.call(true, true)
				otto_t = 5.0
				otto.position.y = pegel - 1.6
				sagen(GAEHN[2], otto.position + Vector3(0, 7.6, 0), 9.0)],
			["dorf_voll", 0.45, P(8, 14.4, 3.0), Vector3(0, 3, 0), -0.12, stell.bind(true, false)],
			["dorf_leer", 0.45, P(8, 13.0, 3.7), Vector3(0, 1, 0), -0.3, stell.bind(false, false)],
			["dorf_platz", 0.45, P(20, 6.4, 0.2), Vector3(0, 1.0, 1), -0.02, stell.bind(false, false)],
			["dorf_haus", 0.45, ort_im(1, 0.0, -2.3, 0.2), ort_im(1, -0.2, 1, 1), -0.05, stell.bind(false, false)],
			["dorf_nacht", 0.97, P(345, 7.2, 0.6), Vector3(0, 1.4, 1.5), 0.02, stell.bind(false, true)]]
