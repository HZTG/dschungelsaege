extends RefCounted
## Update 171: Zerrissene Schatzkarte. Vier Stellen mit je einem Stück, der langweilige Stumpf und Opas Geheimversteck darunter.


## Hier steckt ein Stück der Karte. Dreimal zupacken, dann hat man es.
class Stelle extends "res://verb_ding.gd":
	const TUN := ["[E] An der Schnur ziehen", "[E] Am Brunnen kurbeln", "[E] Mit der Elster handeln", "[E] An der Brotdose rütteln"]
	const WORTE := [["Der Drachen hängt fest.", "Er wackelt schon!", "Plopp! Er ist frei. Hinten klebt ein Stück Papier drauf."],
		["Quietsch!", "Da kommt etwas hoch!", "Eine Flasche! Darin steckt ein Stück Papier."],
		["Tschack! Alles meins!", "Tschack? Einen Knopf gibst du mir dafür?", "Na gut. Das Papier glänzt ja nicht mal."],
		["Klemmt.", "Klemmt immer noch.", "Das Brot ist sechzig Jahre alt. Darunter liegt ein Stück Papier."]]
	const GRIFF := [Vector3(0, 1.2, -0.7), Vector3(0, 1.1, 0), Vector3(0, 1.5, 0), Vector3(0, 1.0, 0)]
	var ding: Node3D
	var papier: Node3D
	var n_ := 0
	var ruck := 0.0
	var weg_t := 0.0

	func bauen() -> void:
		koerper(teil("KStelle%d" % z))
		ding = gelenk([Vector3(0, 3.0, -0.25), Vector3(0, 0.35, 0), Vector3(0, 1.45, 0), Vector3(0, 1.02, 0.22)][z])
		teil(["KDrachen", "KEimer", "KElster", "KDeckel"][z], Vector3.ZERO, 0.0, ding)
		papier = gelenk(GRIFF[z] + Vector3(0, 0.55, 0))
		teil("Schnipsel", Vector3.ZERO, 0.0, papier)
		licht(GRIFF[z] + Vector3(0, 1.0, -0.6), Color(1.0, 0.85, 0.5), 4.0, 1.0)
		staub(GRIFF[z] + Vector3(0, 0.4, 0), Color(1.0, 0.9, 0.5), 5, 2.4, Vector3(0, 0.35, 0), 0.7, 0.05, 0.0)
		papier.visible = false

	func hab() -> bool:
		return sp.hat("k", z)

	func nah(delta: float) -> void:
		ruck = maxf(0.0, ruck - delta * 1.8)
		var g := 1.0 if hab() else 0.0
		match z:
			0:
				ding.position = ding.position.lerp(Vector3(0, 3.0, -0.25).lerp(Vector3(0.9, 0.25, -1.3), g), minf(1.0, delta * 3.0))
				ding.rotation = Vector3(-1.3 * g, 0.4 * g, sin(uhr * 1.3) * 0.06 * (1.0 - g) + sin(uhr * 20.0) * 0.25 * ruck)
			1:
				var h: float = 0.35 + 0.42 * (3 if g > 0.0 else n_)
				ding.position.y = move_toward(ding.position.y, h, delta * 0.7)
				ding.rotation.z = sin(uhr * 3.0) * 0.1 * ruck
			2:
				ding.position = ding.position.lerp(Vector3(-0.55 * g, 1.45 + 0.35 * ruck * absf(sin(uhr * 12.0)), 0), minf(1.0, delta * 8.0))
				ding.rotation.y = sin(uhr * 0.7) * 0.5 + ruck * sin(uhr * 14.0) * 0.4
			3:
				ding.rotation.x = lerpf(ding.rotation.x, 1.9 * g + 0.16 * ruck * absf(sin(uhr * 18.0)), minf(1.0, delta * 9.0))
		if weg_t > 0.0:
			weg_t -= delta
			papier.position.y += delta * 0.35
			papier.rotation.y += delta * 2.4
			papier.visible = weg_t > 0.0

	func bitte(s: int, was: String, _i: int) -> void:
		if was != "zieh" or hab() or not bei(s, mitte(), 5.5):
			return
		n_ += 1
		if n_ < 3:
			alle("ruck", [n_, 0])
			return
		sp.daten().k.append(z)
		sp.daten().f[str(z)] = 2
		var voll: bool = sp.liste("k").size() >= sp.STUMPF
		if voll:
			sp.daten().f[str(sp.STUMPF)] = 1
		var m: float = sp.geld(6.0)
		main._send_team(0, "%s hat ein Stück Schatzkarte gefunden, %d von 4. +%s Geld" % [main._pname(s), sp.liste("k").size(), main.fmt(m)])
		alle("ruck", [3, s])

	func fx(_was: String, d: Array) -> void:
		n_ = int(d[0])
		ruck = 1.0
		sagen(WORTE[z][clampi(n_ - 1, 0, 2)], GRIFF[z] + Vector3(0, 1.5, 0), 3.2)
		ton(["wusch", "creak", "schnatter", "scheppern"][z], welt(GRIFF[z]), -2.0, 1.2)
		funken(GRIFF[z], Color(0.95, 0.85, 0.5) if n_ == 3 else Color(0.5, 0.65, 0.35), 12)
		if n_ == 3:
			papier.position = GRIFF[z] + Vector3(0, 0.55, 0)
			papier.visible = true
			weg_t = 2.2
			ton("perfekt", welt(GRIFF[z]))
			if int(d[1]) == main._my_id():
				spaeter(2.0, func():
					if main.overlay_kind == "":
						main.open_overlay("vb_karte"))

	func target() -> Array:
		if not schaut(welt(GRIFF[z]), 3.4, 0.7):
			return []
		return ["karte"] if hab() else ["zieh"]

	func prompt(t: Array) -> String:
		return "[E] Die Schatzkarte ansehen" if t[0] == "karte" else TUN[z]

	func use(t: Array) -> void:
		if t[0] == "karte":
			main.open_overlay("vb_karte")
		else:
			will("zieh")

	func selbsttest() -> Array:
		n_ = 0
		var f := []
		for i in 3:
			if hab():
				f.append("verb stueck %d zu frueh" % z)
			if main.local_player:
				main.local_player.global_position = mitte() + Vector3(0, 0.2, 0)
			bitte(1, "zieh", 0)
		if main.local_player and not hab():
			f.append("verb stueck %d fehlt" % z)
		return f

	func bilder() -> Array:
		return [["karte%d" % z, 0.45, Vector3(1.6, 0, -4.6), GRIFF[z], 0.02, func(): sp.daten()["k"] = []]]


## Ein ganz normaler Stumpf mit einem ehrlichen Schild. Ohne Karte passiert hier nichts.
class Stumpf extends "res://verb_ding.gd":
	const LUKE := Vector3(0, 0.9, 0)
	const NICHTS := ["Ein Stumpf. Ganz normal.", "Wirklich nur ein Stumpf.", "Der Stumpf schaut unschuldig.", "Hier ist nichts. Steht doch auf dem Schild."]
	var deckel: Node3D
	var schein: MeshInstance3D
	var n_ := 0
	var ruck := 0.0
	var auf := 0.0

	func bauen() -> void:
		koerper(teil("LangStumpf"))
		deckel = gelenk(Vector3(0, 0.98, 1.0))
		teil("LangDeckel", Vector3(0, 0, -1.0), 0.0, deckel)
		schein = teil("LangSchein")
		var l: Label3D = sp.d.schild("HIER GIBT ES\nNICHTS\nZU SEHEN", node, Vector3(2.15, 1.42, -1.53), 44, Color(0.26, 0.14, 0.06), PI)
		l.line_spacing = -8.0
		l.double_sided = false
		auf = 1.0 if x() > 0 else 0.0
		zeigen()

	func voll() -> bool:
		return sp.liste("k").size() >= sp.STUMPF

	func zeigen() -> void:
		schein.visible = x() > 0

	func nah(delta: float) -> void:
		ruck = maxf(0.0, ruck - delta * 1.6)
		auf = move_toward(auf, 1.0 if x() > 0 else 0.0, delta * 0.9)
		deckel.rotation = Vector3(1.75 * smoothstep(0.0, 1.0, auf), 0, sin(uhr * 22.0) * 0.05 * ruck)

	func bitte(s: int, was: String, _i: int) -> void:
		if not bei(s, mitte(), 6.0):
			return
		if was == "schau" and x() == 0:
			n_ += 1
			if not voll():
				alle("nichts", [(n_ - 1) % NICHTS.size()])
			elif n_ < 4:
				alle("ruck", [n_])
			else:
				merke(1)
				alle("auf")
				sp.fertig(z, s, 2.0)

	func fx(was: String, d: Array) -> void:
		ruck = 1.0
		if was == "nichts":
			sagen(NICHTS[clampi(int(d[0]), 0, NICHTS.size() - 1)], LUKE + Vector3(0, 1.4, 0))
			ton("klopf", welt(LUKE), -4.0, 0.9)
		elif was == "ruck":
			sagen(["Moment mal. Das klingt hohl!", "Da ist ein Spalt!", "Gleich geht er auf!"][clampi(int(d[0]) - 1, 0, 2)], LUKE + Vector3(0, 1.4, 0))
			ton("creak", welt(LUKE), 0.0, 0.8)
			funken(LUKE, Color(0.5, 0.62, 0.3), 14)
		else:
			ton("rumpel", welt(LUKE), 0.0, 0.9)
			ton("creak", welt(LUKE), 2.0, 0.5)
			sagen("Unter dem Stumpf führt eine Leiter nach unten!", LUKE + Vector3(0, 2.4, 0), 4.0)
			for i in 3:
				funken(LUKE + Vector3(0, 0.3 * i, 0), Color(1.0, 0.85, 0.45), 18)

	func target() -> Array:
		if not schaut(welt(LUKE), 3.8, 0.7):
			return []
		return ["rein"] if x() > 0 else ["schau"]

	func prompt(t: Array) -> String:
		return "[E] Die Leiter hinunterklettern" if t[0] == "rein" else ("[E] Am Stumpf rütteln" if voll() else "[E] Den Stumpf ansehen")

	func use(t: Array) -> void:
		if t[0] == "rein":
			var v: Node = sp.dinge[sp.VERSTECK]
			sp.reisen(sp.VERSTECK, v.welt(Vector3(2.7, 0, 1.6)), v.welt(Vector3(-1.5, 0, -2.0)))
		else:
			will("schau")

	## Fenster "vb_karte": die Stücke liegen auf dem Tisch, was fehlt, bleibt leer. Fenster "vb_buch": Opas Heft
	func fenster(kind: String, body: Node) -> void:
		var g: Node = main.guistil
		if kind == "vb_buch":
			main.overlay_title.text = "OPAS HEFT"
			for s in HEFT:
				g.kachel(body, s[0], g.GOLD, s[1], "[font_size=20]%s[/font_size]" % tr(s[2]), [])
			return
		main.overlay_title.text = "ZERRISSENE SCHATZKARTE"
		var k: Array = sp.liste("k")
		var r := GridContainer.new()
		r.columns = 2
		r.add_theme_constant_override("h_separation", 0 if voll() else 10)
		r.add_theme_constant_override("v_separation", 0 if voll() else 10)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.add_child(r)
		for i in 4:
			var t := TextureRect.new()
			t.texture = main.icon_tex("vb_s%d" % i)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(300, 220)
			r.add_child(t)
			if not sp.hat("k", i):
				t.modulate = Color(0, 0, 0, 0.13)
				var l := Label.new()
				l.text = "Zone %d" % int(sp.ORTE[i][2])
				l.add_theme_font_size_override("font_size", 30)
				l.add_theme_color_override("font_color", Color(0.36, 0.22, 0.1))
				l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				var halt := Control.new()  # das Schild soll nicht mit dem Schatten blass werden
				halt.custom_minimum_size = t.custom_minimum_size
				r.remove_child(t)
				t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				halt.add_child(t)
				halt.add_child(l)
				r.add_child(halt)
		var satz: String = "Vier Stücke gehören zusammen. Du hast %d. Die anderen liegen neben dem Waldweg." % k.size()
		if entdeckt_():
			satz = "Das rote Kreuz war Opas Geheimversteck."
		elif voll():
			satz = "Alle Stücke passen! Das rote Kreuz liegt in Zone 2, bei einem Schild und einem ganz normalen Stumpf. Da bist du bestimmt schon oft vorbeigelaufen."
		g.kachel(body, "vb_karte", g.GOLD, "Schatzkarte", satz, [["Weltkarte ansehen", true, func(): main.open_overlay("weltkarte")]])

	func entdeckt_() -> bool:
		return sp.entdeckt(z)

	const HEFT := [
		["vb_stumpf", "Seite 1", "Das ist mein geheimes Versteck. Zutritt nur für Ewald (8 Jahre) und Herrn Klops (Affe aus Stoff)."],
		["vb_dorf", "Seite 2", "Im Bergsee bei Zone 7 liegt ein ganzes Dorf unter Wasser! Wenn es lange trocken ist, kann man hineingehen. Der Bürgermeister ist ein Fisch."],
		["vb_wurzel", "Seite 3", "Bei Zone 9 geht es unter die Wurzeln. Da unten leuchtet alles. Ich habe mein Ohr an eine Wurzel gehalten. Der Baum hat gerechnet. Falsch."],
		["vb_labyrinth", "Seite 4", "Bei Zone 10 wachsen Hecken im Kreis. In der Mitte wohnt Baldrian. Ihm ist so langweilig, dass er mit mir gespielt hat, bis es dunkel war."],
		["vb_karte", "Letzte Seite", "Ich werde jetzt groß und muss arbeiten. Deshalb zerreiße ich die Karte. Wer alle vier Stücke findet, hat noch genug Zeit zum Spielen. Das ist der wichtigste Schatz."],
	]

	func selbsttest() -> Array:
		var f := []
		if not voll():
			f.append("verb karte nicht voll")
		if sp.ziel().is_empty():
			f.append("verb ziel fehlt")
		n_ = 0
		if main.local_player:
			main.local_player.global_position = mitte() + Vector3(0, 1.0, -2.0)
		for i in 4:
			bitte(1, "schau", 0)
		if main.local_player and (x() != 1 or not sp.entdeckt(sp.VERSTECK) or not sp.ziel().is_empty()):
			f.append("verb stumpf bleibt zu")
		return f

	func bilder() -> Array:
		return [["stumpf", 0.45, Vector3(1.0, 0, -5.4), Vector3(0.6, 1, 0), -0.05, func(): sp.daten().x.erase(str(z))],
			["stumpf_auf", 0.45, Vector3(-1.8, 0, -4.2), LUKE, -0.1, func(): sp.daten().x[str(z)] = 1],
			["fenster", 0.45, Vector3(1.0, 0, -5.4), Vector3(0.6, 1, 0), 0.0, func():
				sp.daten()["k"] = [0, 2, 3]
				main.open_overlay("vb_karte")],
			["fenster_voll", 0.45, Vector3(1.0, 0, -5.4), Vector3(0.6, 1, 0), 0.0, func():
				sp.daten()["k"] = [0, 1, 2, 3]
				main.open_overlay("vb_karte")]]


## Opas Geheimversteck: eine kleine Höhle aus Brettern, so wie er sie mit acht Jahren verlassen hat.
class Versteck extends "res://verb_ding.gd":
	const TRUHE := Vector3(-3.0, 0, -2.2)
	const HEFT_P := Vector3(0.5, 0.95, -2.75)
	const UHR := Vector3(3.55, 1.12, -1.3)
	const KLOPS := Vector3(-3.35, 0.72, 1.3)
	const LEITER := Vector3(3.6, 0, 2.5)
	const AFFE := ["Herr Klops sagt nichts. Er ist aus Stoff.", "Herr Klops schaut dich an. Er hat lange gewartet.", "Herr Klops riecht nach Keks.", "Auf seinem Schild steht: Bester Freund von Ewald."]
	const LIED := [0, 4, 7, 12, 11, 7, 4, 7, 5, 9, 12, 9, 7, 4, 2, 0]
	var deckel: Node3D
	var gold: MeshInstance3D
	var flieger: Array = []
	var walze: Node3D
	var auf := 0.0
	var spielt := 0.0
	var affe: Node3D
	var druck := 0.0
	var n_ := 0

	func bauen() -> void:
		koerper(teil("Versteck"))
		koerper(teil("VersteckMoebel"))
		gold = teil("VTruheGold", TRUHE)
		deckel = gelenk(TRUHE + Vector3(0, 0.62, -0.36))
		teil("VTruheDeckel", Vector3.ZERO, 0.0, deckel)
		walze = gelenk(UHR)
		teil("VSpieluhr", Vector3.ZERO, 0.0, walze)
		affe = gelenk(KLOPS)
		teil("VKlops", Vector3.ZERO, 0.0, affe)
		flieger = []
		for i in 3:
			flieger.append(teil("VFlieger", Vector3(-1.6 + 1.5 * i, 2.25, -0.4 + 0.7 * (i % 2)), 0.6 * i))
		licht(Vector3(0.4, 2.1, 0.2), Color(1.0, 0.76, 0.44), 9.0, 2.6, true)
		licht(Vector3(-2.6, 1.7, -1.0), Color(1.0, 0.7, 0.4), 5.0, 1.2, true)
		licht(LEITER + Vector3(0, 2.4, -0.3), Color(0.8, 0.95, 1.0), 4.0, 1.6, true)
		auf = 1.0 if x() > 0 else 0.0
		var l: Label3D = sp.d.schild("MEIN PLAN", node, Vector3(0.4, 2.52, -3.27), 34, Color(0.3, 0.16, 0.08), PI)
		l.rotation.y = 0.0

	func nah(delta: float) -> void:
		auf = move_toward(auf, 1.0 if x() > 0 else 0.0, delta * 0.8)
		deckel.rotation.x = -1.8 * smoothstep(0.0, 1.0, auf)
		druck = maxf(0.0, druck - delta * 2.0)
		affe.scale = Vector3(1.0 + 0.2 * druck, 1.0 - 0.25 * druck, 1.0 + 0.2 * druck)
		for i in flieger.size():
			flieger[i].rotation = Vector3(0.05 * sin(uhr + i), 0.6 * i + 0.25 * sin(uhr * 0.4 + i * 2.0), 0.08 * sin(uhr * 0.9 + i))
		if spielt > 0.0:
			spielt -= delta
			walze.rotation.y += delta * 1.6

	func bitte(s: int, was: String, _i: int) -> void:
		if not bei(s, mitte(), 9.0):
			return
		match was:
			"truhe":
				if x() > 0:
					return
				merke(1)
				var m: float = sp.geld(60.0)
				for p in dabei(12.0):
					main._give(p.peer_id, "juwel", 1)
				main._send_team(0, "%s hat Opas Schatztruhe geöffnet. +%s Geld für alle!" % [main._pname(s), main.fmt(m)])
				alle("truhe")
			"klops":
				n_ += 1
				alle("klops", [(n_ - 1) % AFFE.size()])
			"uhr":
				alle("uhr")

	func fx(was: String, d: Array) -> void:
		match was:
			"truhe":
				ton("creak", welt(TRUHE), 0.0, 0.7)
				ton("fanfare", null_ort(), -6.0)
				sagen("Murmeln, eine Schleuder und ganz viel Taschengeld!", TRUHE + Vector3(0, 1.9, 0.3), 5.0)
				for i in 4:
					spaeter(0.5 + 0.2 * i, func(): funken(TRUHE + Vector3(0, 0.9, 0), Color(1.0, 0.82, 0.3), 16))
			"klops":
				druck = 1.0
				sagen(AFFE[clampi(int(d[0]), 0, AFFE.size() - 1)], KLOPS + Vector3(0, 1.35, 0))
				ton("quiek", welt(KLOPS), -6.0, 1.3)
			"uhr":
				if spielt > 0.0:
					return
				spielt = LIED.size() * 0.34 + 0.6
				for i in LIED.size():
					spaeter(0.34 * i, func(): ton("ping", welt(UHR), -6.0, pow(2.0, LIED[i] / 12.0) * 0.8))

	func null_ort() -> Vector3:
		return welt(Vector3(0, 1.5, 0))

	func target() -> Array:
		if ich().length() > 9.0:
			return []
		for t in [["raus", LEITER + Vector3(0, 1.3, 0)], ["truhe", TRUHE + Vector3(0, 0.6, 0)], ["heft", HEFT_P], ["uhr", UHR + Vector3(0, 0.2, 0)], ["klops", KLOPS + Vector3(0, 0.4, 0)]]:
			if (t[0] != "truhe" or x() == 0) and schaut(welt(t[1]), 2.9, 0.86):
				return [t[0]]
		return []

	func prompt(t: Array) -> String:
		return {"raus": "[E] Nach oben klettern", "truhe": "[E] Die Truhe öffnen", "heft": "[E] In Opas Heft lesen", "uhr": "[E] Die Spieluhr aufziehen", "klops": "[E] Herrn Klops drücken"}[t[0]]

	func use(t: Array) -> void:
		match t[0]:
			"raus":
				var s: Node = sp.dinge[sp.STUMPF]
				sp.reisen(sp.STUMPF, s.welt(Vector3(0, 0, -2.6)), s.welt(Vector3(0, 0, -9.0)))
			"heft":
				main.open_overlay("vb_buch")
			_:
				will(t[0])

	func selbsttest() -> Array:
		if main.local_player:
			main.local_player.global_position = mitte() + Vector3(0, 0.2, 0)
			var g: float = main.money
			bitte(1, "truhe", 0)
			var h: float = main.money
			bitte(1, "truhe", 0)
			if h <= g or main.money != h:
				return ["verb truhe"]
		return []

	func bilder() -> Array:
		return [["versteck", 0.45, Vector3(2.6, 0, 1.9), Vector3(-1.2, 1, -1.6), -0.1, func(): sp.daten().x.erase(str(z))],
			["versteck_b", 0.45, Vector3(-0.6, 0, 0.6), Vector3(-3.0, 0.8, -2.2), -0.2, func(): sp.daten().x[str(z)] = 1],
			["versteck_c", 0.45, Vector3(-1.4, 0, -1.6), Vector3(3.4, 1.0, 1.6), -0.08, func(): pass]]
