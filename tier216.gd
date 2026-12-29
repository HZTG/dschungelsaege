extends "res://einfallort.gd"
## Update 216 "Tiere und Freunde": Grundlage der neuen Sachen (alle hängen an funktionen.gd, Modelle art/tiere216.py).
## REIHE216 = [Modul, ab Zone, Satz zum ersten Mal]. Der Host bringt sie nacheinander, alle paar Minuten eine (prog.neu216 = [Module]).
## Dazu die drei neuen Tiere als Figuren: figur() baut sie, bewegen() lässt sie leben.

const NEU := "tiere216"
const REIHE216 := [
	["wildtiere", 1, "Im Wald sind neue Tiere eingezogen: ein Otter, ein Tukan und ein Gürteltier. Schaut euch einmal um!"],
	["affenwurf", 2, "Affe Fips will fliegen! Im Südwesten vom Camp dürft ihr ihn werfen. Wer kommt am weitesten?"],
	["wackelturm", 2, "Im Nordosten vom Camp steht ein dicker Stumpf für den Wackelturm. Wer ihn umwirft, trägt den Blödelhut!"],
	["tukanpost", 2, "An der Nordstraße wohnt jetzt Tukan Paule. Er bringt euren Freunden Nachrichten. Fast richtig."],
	["schnecken", 3, "Im Südosten vom Camp gibt es jetzt Schneckenrennen! Es wird sehr langsam und sehr spannend."],
	["otterbach", 2, "Im Wald haben Otter eine Rutsche gebaut, und ihr dürft mitrutschen. Folgt den Pfeilen am Boden!"],
	["zweisaege", 2, "Unter der Werkzeug-Wand lag eine lange Säge für zwei. Schaut einen Riesenbaum an und setzt sie an!"],
	["fotoraetsel", 2, "Neben der Foto-Wand gibt es jetzt Foto-Rätsel. Wer findet den Ort auf dem Bild?"],
	["kapimehr", 2, "Euer Kapi hat geübt: Es schwimmt mit euch, zieht einen Karren und hört abends der Band zu."],
]
const FEDERN := preload("res://schwung.gd")
const ERSTE_S := 90.0
const ABSTAND_S := 260.0

static var probe := false        # nur im Selbsttest: alles ist schon da
static var takt := 0.0           # Host: Zeit bis zur nächsten Sache


func _init_216(nm: String) -> void:
	for i in REIHE216.size():
		if REIHE216[i][0] == nm:
			nr = 200 + i
			ab = REIHE216[i][1]


func offen() -> bool:
	return alle or probe or fk.orte_alle or REIHE216[nr - 200][0] in main.prog.get("neu216", [])


## Host, von wildtiere.gd aus: die nächste Sache kommt
func naechste(delta: float) -> void:
	if alle or main.tutor and not main.tutor.fertig():
		return
	var da: Array = main.prog.get_or_add("neu216", [])
	if da.size() >= REIHE216.size():
		return
	takt += delta
	if takt < (ERSTE_S if da.is_empty() else ABSTAND_S):
		return
	for r in REIHE216:
		if not r[0] in da and main.unlocked_zone >= int(r[1]):
			takt = 0.0
			da.append(r[0])
			main._send_team(0, r[2])
			if fk.get(r[0]).get("node"):
				fk.wegvogel.zu_ort.rpc(r[0])
			main.sync_prog.rpc(main.prog)
			return


func neu(name: String, pos := Vector3.ZERO, eltern: Node3D = null, ry := 0.0, gr := 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern if eltern else node, NEU, name, pos, ry, gr)
	mi.visibility_range_end = 120.0
	return mi


func ton(nm: String, wohin: Vector3, laut := 0.0, hoch := 1.0) -> void:
	if not headless:
		main.play_sfx(nm, wohin, laut, hoch)


## Der eigene Spieler ist höchstens r Meter weg (nur dann bewegt sich etwas)
func hier(r := 45.0) -> bool:
	return not headless and main.local_player != null and main._flat(main.local_player.global_position).distance_to(main._flat(node.global_position)) < r


func leute(r: float) -> Array:
	return main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(node.global_position)) < r)


## Spieler peer macht dauer Sekunden lang eine Pose: f(p, t) setzt Arme und Beine (quatsch.gd)
func pose_an(peer: int, dauer: float, f: Callable) -> void:
	if main._player(peer):
		fk.team.quatsch.tun[peer] = {"art": "fn", "t": 0.0, "dauer": dauer, "f": f}


## Nur für Kontrollbilder: die eigene Figur von außen, ohne Anzeigen. aus = wieder wie vorher
func bildkamera(von: Vector3, nach: Vector3, aus := false) -> void:
	var lp = main.local_player
	var c := get_node_or_null("BildKamera") as Camera3D
	if lp.first_person != aus:
		lp.toggle_view()
	main.ui_root.visible = aus
	if aus:
		if c:
			c.queue_free()
		lp.cam.make_current()
		return
	if c == null:
		c = Camera3D.new()
		c.name = "BildKamera"
		c.fov = 60.0
		add_child(c)
	c.look_at_from_position(von, nach)
	c.make_current()


# ---------------------------------------------------------------- Figuren

## Teile: [Name, Drehpunkt in Godot]
const FIGUREN := {
	"otter": {"k": "OtterK", "kopf": ["OtterKopf", Vector3(0, 0.56, 0)], "arm_l": ["OtterArmL", Vector3(-0.15, 0.52, 0)], "arm_r": ["OtterArmR", Vector3(0.15, 0.52, 0)], "schwanz": ["OtterSchwanz", Vector3(0, 0.12, 0.13)]},
	"tukan": {"k": "TukanK", "kopf": ["TukanKopf", Vector3(0, 0.55, 0)], "arm_l": ["TukanFluegelL", Vector3(-0.17, 0.5, 0.02)], "arm_r": ["TukanFluegelR", Vector3(0.17, 0.5, 0.02)]},
	"guertel": {"k": "GuertelK", "kopf": ["GuertelKopf", Vector3(0, 0.22, -0.22)], "schwanz": ["GuertelSchwanz", Vector3(0, 0.17, 0.34)]},
}


## {art, n, k (wippt), kopf, arm_l, arm_r, schwanz, beine, kugel, unter}. Vorne ist -Z
func figur(art: String, eltern: Node3D, pos := Vector3.ZERO, ry := 0.0, gr := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	n.scale = Vector3.ONE * gr
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	var d: Dictionary = FIGUREN[art]
	var f := {"art": art, "n": n, "k": k, "was": "", "phase": randf() * 9.0, "beine": []}
	f["rumpf"] = neu(d.k, Vector3.ZERO, k)
	for t in ["kopf", "arm_l", "arm_r", "schwanz"]:
		if d.has(t):
			f[t] = neu(d[t][0], d[t][1], k)
	if art == "tukan":
		f["unter"] = neu("TukanUnter", Vector3(0, 0.05, -0.14), f.kopf)
	if art == "guertel":
		for p in [Vector3(-0.12, 0.13, -0.14), Vector3(0.12, 0.13, -0.14), Vector3(-0.12, 0.13, 0.16), Vector3(0.12, 0.13, 0.16)]:
			f.beine.append(neu("GuertelBein", p, k))
		f["kugel"] = neu("GuertelKugel", Vector3(0, 0.24, 0), n)
		f.kugel.visible = false
	return f


## Jedes Bild. tempo in m/s. was: "" steht oder läuft, "liegt" rutscht auf dem Bauch, "jubel", "surf", "flug", "kugel", "redet", "schlaf"
func bewegen(f: Dictionary, delta: float, tempo := 0.0, was := "") -> void:
	f.phase = float(f.phase) + delta
	var t: float = f.phase
	var k: Node3D = f.k
	f["weg"] = float(f.get("weg", 0.0)) + tempo * delta
	var g := sin(float(f.weg) * 9.0)
	var geht := clampf(tempo, 0.0, 1.0)
	if not f.has("schwung"):
		f["schwung"] = FEDERN.new()
	var s: FEDERN = f.schwung
	s.tick(delta, tempo, f.n.rotation.y)
	# schaut hierhin und dorthin und hält dazwischen still, statt zu pendeln
	var kopf := Vector3(sin(t * 1.3) * 0.06, (absi(int(t / 1.9) * 7919) % 9 - 4) * 0.13, sin(t * 0.9) * 0.08)
	var lage := Vector3.ZERO
	var hoch := absf(g) * 0.05 * geht
	match str(f.art):
		"otter":
			var al := Vector3(0.25 + sin(t * 2.0) * 0.1, 0, 0.15)
			var ar := Vector3(0.25 - sin(t * 2.0) * 0.1, 0, -0.15)
			lage.z = g * 0.14 * geht
			match was:
				"liegt":
					lage = Vector3(-1.35, 0, sin(t * 7.0) * 0.12)
					hoch = 0.2
					kopf = Vector3(1.15, sin(t * 3.0) * 0.2, 0)
					al = Vector3(2.9, 0, 0.3)
					ar = Vector3(2.9, 0, -0.3)
				"jubel":
					hoch = absf(sin(t * 9.0)) * 0.22
					al = Vector3(2.7 + sin(t * 16.0) * 0.3, 0, 0.3)
					ar = Vector3(2.7 - sin(t * 16.0) * 0.3, 0, -0.3)
				"surf":  # steht seitlich auf dem Stamm und hält das Gleichgewicht
					var w := sin(t * 2.6) * 0.2
					lage = Vector3(-0.1, 0, w)
					al = Vector3(0.2, 0, -1.35 + w * 1.5)
					ar = Vector3(0.2, 0, 1.35 + w * 1.5)
					kopf = Vector3(0, sin(t * 0.8) * 0.5, -w)
				"redet":
					al.x = 0.9 + sin(t * 8.0) * 0.4
					kopf.x = sin(t * 9.0) * 0.1
			f.arm_l.rotation = al
			f.arm_r.rotation = ar
			f.schwanz.rotation = Vector3(0.1 + (0.9 if was == "liegt" else 0.0) - s.nick, lerpf(sin(t * 2.4) * 0.4, sin(float(f.weg) * 9.0 - 0.9) * 0.5, geht) - s.gier * 0.9, 0)
		"tukan":
			var fl := 0.08 + maxf(0.0, sin(t * 0.8) - 0.93) * 8.0 * absf(sin(t * 18.0))
			var auf := maxf(0.0, sin(t * 0.63) - 0.86) * 2.2 * absf(sin(t * 12.0))
			hoch = absf(g) * 0.1 * geht
			if was == "flug":
				fl = 0.7 + sin(t * 17.0) * 0.75
				lage.x = -0.75
				hoch = sin(t * 17.0) * -0.05
				kopf = Vector3(0.6, 0, 0)
			elif was == "redet":
				auf = absf(sin(t * 13.0)) * 0.45
				kopf = Vector3(sin(t * 6.0) * 0.14, sin(t * 2.0) * 0.2, 0)
			elif was == "schlaf":
				kopf = Vector3(-0.35, 1.9, 0)
				auf = 0.0
			f.arm_l.rotation.z = -fl
			f.arm_r.rotation.z = fl
			f.unter.rotation.x = -auf
		"guertel":
			var ku := was == "kugel"
			f.kugel.visible = ku
			k.visible = not ku
			if ku:
				f.kugel.rotation.x = -float(f.weg) / 0.24
				f.kugel.position.y = 0.24 + absf(sin(float(f.weg) * 2.1)) * 0.12 * geht
				return
			for i in 4:
				f.beine[i].rotation.x = sin(float(f.weg) * 15.0 + (PI if i in [1, 2] else 0.0)) * 0.7 * geht
			kopf = Vector3(-0.25 + sin(t * 5.0) * 0.12, sin(t * 1.1) * 0.35, 0) if tempo < 0.1 else Vector3(sin(t * 9.0) * 0.06, 0, 0)
			f.schwanz.rotation = Vector3(0.1, sin(t * 3.0) * 0.4, 0)
	var weich := minf(1.0, delta * 9.0)
	if was in ["", "redet"]:   # Anlaufen, Bremsen und Kurven gehen durch den ganzen Körper, der Kopf hält dagegen
		lage += Vector3(s.nick * 0.6 - 0.08 * geht, 0, s.gier * 0.2)
		kopf += Vector3(-s.nick * 0.9, s.gier * 0.7, -lage.z * 0.7)
	k.rotation = k.rotation.lerp(lage, weich)
	k.position.y = lerpf(k.position.y, hoch, minf(1.0, delta * 20.0))
	f.kopf.rotation = f.kopf.rotation.lerp(kopf, weich)


## Dreht die Figur weich in die Richtung d
func dreht(f: Dictionary, d: Vector3, delta: float, wie := 7.0) -> void:
	if Vector2(d.x, d.z).length() > 0.01:
		f.n.global_rotation.y = lerp_angle(f.n.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * wie))
