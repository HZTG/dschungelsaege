extends RefCounted
## Update 196: vierzehn weitere kleine Szenen im Wald. waldzufall.gd sucht Zeit und Platz aus und ruft hier bauen() einmal und lauf() jedes Bild.
## w = waldzufall.gd (Werkzeuge: fk.teil, modell, bogen, sagt, main), f = w.sz.f (Figuren der Szene, immer mit "n").
## Vorne ist -Z, dort steht der Spieler.

const FIG := preload("res://figuren.gd")
const TIER := preload("res://tierfigur.gd")
## je Szene: Sekunden, Sekunde fürs Kontrollbild, [ab, wer, Höhe, Satz, Klang, Tonhöhe]
const SZENEN := [
	["gaense", 24.0, 11.6, [[1.0, "gans", 1.5, "Immer schön in einer Reihe!", "ente", 0.8], [8.5, "gans", 1.5, "Eins, zwei ... und wo ist drei?", "ente", 0.8], [11.0, "k2", 0.9, "Ich zähle Blätter!", "kueken", 1.2], [14.0, "gans", 1.5, "Drei. Gut. Weiter!", "ente", 0.9]]],
	["igel", 25.0, 9.0, [[1.0, "igel", 1.6, "Drei Bananen. Das reicht für den Winter.", "", 1.0], [8.0, "igel", 1.6, "Hm. Das waren doch eben noch drei.", "", 1.0], [13.5, "igel", 1.6, "Und jetzt ist es nur noch eine.", "", 1.0], [18.5, "igel", 1.6, "Dann gibt es diesen Winter eben Suppe.", "", 1.0]]],
	["chor", 26.0, 7.0, [[0.8, "affe", 1.7, "Und eins, und zwei, und ...", "klack", 1.2], [8.5, "affe", 1.7, "Nummer drei! Du bist zu spät!", "schnatter", 1.0], [11.0, "f2", 1.1, "Ich bin nicht spät. Ich bin das Echo.", "quak", 0.7], [21.0, "affe", 1.7, "Wunderschön. Mir kommen die Tränen.", "applaus", 1.0]]],
	["foto", 24.0, 9.2, [[1.0, "affe", 1.7, "Bauch rein, Federn raus!", "schnatter", 1.0], [6.0, "pfau", 1.9, "Ist das meine schöne Seite?", "", 1.0], [10.5, "affe", 1.7, "Du hast geblinzelt. Noch einmal!", "schnatter", 1.1], [18.0, "pfau", 1.9, "Ich will zwanzig Abzüge. In Groß.", "", 1.0]]],
	["verstecken", 27.0, 6.0, [[0.8, "a", 1.7, "Eins! Zwei! Viele! Ich komme!", "schnatter", 1.0], [8.0, "b", 1.6, "Ich bin gar nicht hier.", "kicher", 1.3], [11.0, "a", 1.7, "Schade. Hier ist er nicht.", "schnatter", 1.0], [17.0, "a", 1.7, "Du hast gewonnen! Komm raus!", "schnatter", 1.0], [20.0, "b", 1.6, "Das ist ein Trick.", "kicher", 1.3]]],
	["hut", 23.0, 6.0, [[1.0, "m", 2.3, "Wo ist nur mein Hut? Ich habe überall gesucht!", "", 1.0], [6.5, "eule", 1.0, "Huhu. Schau mal auf deinen Kopf.", "huhu", 1.0], [10.0, "m", 2.3, "Da ist er ja! Danke, du kluger Vogel!", "pling", 1.0], [15.0, "m", 2.3, "So. Und wo ist jetzt mein Bart?", "", 1.0]]],
	["ei", 24.0, 13.0, [[1.0, "huhn", 1.2, "Gack. Gack. Gleich ist es so weit.", "huhn", 1.0], [9.8, "frosch", 0.9, "Quak! Mama?", "quak", 1.3], [13.0, "huhn", 1.2, "Er hat meine Augen.", "huhn", 1.1], [17.0, "frosch", 0.9, "Und wann lerne ich fliegen?", "quak", 1.3]]],
	["brot", 23.0, 7.0, [[1.0, "baer", 2.4, "Erst waschen, dann essen. So gehört sich das.", "spritz", 1.0], [9.0, "baer", 2.4, "Nanu? Es wird ja immer kleiner.", "spritz", 1.2], [14.0, "baer", 2.4, "Jetzt ist es weg. Aber sehr sauber.", "", 1.0]]],
	["torte", 24.0, 9.0, [[1.5, "torte", 1.4, "Hau ruck! Hau ruck!", "", 1.0], [8.0, "torte", 1.4, "Vorsicht, die Kirsche wackelt!", "", 1.0], [14.0, "torte", 1.4, "Wer hat eigentlich Geburtstag?", "", 1.0], [18.5, "torte", 1.4, "Egal. Hau ruck!", "", 1.0]]],
	["witz", 27.0, 4.6, [[1.0, "tukan", 1.5, "Was ist grün und klopft an die Tür?", "pop", 1.0], [6.0, "tukan", 1.5, "Ein Klopfsalat!", "bongo", 1.0], [8.5, "frosch", 1.0, "Quak. Den verstehe ich nicht.", "quak", 1.0], [13.0, "tukan", 1.5, "Was liegt am Strand und spricht undeutlich? Eine Nuschel!", "bongo", 1.0], [18.5, "frosch", 1.0, "HAHAHA! Jetzt habe ich den ersten verstanden!", "quak", 1.5]]],
	["zwerg", 40.0, 2.0, []],
	["angeln", 24.0, 11.5, [[1.0, "a", 1.7, "Psst. Hier wohnt ein ganz großer Fisch.", "", 1.0], [7.0, "a", 1.7, "Er beißt! Er beißt!", "schnatter", 1.3], [11.5, "a", 1.7, "Ein Schuhfisch! Größe vierundvierzig!", "schnatter", 1.0], [17.0, "a", 1.7, "Jetzt brauche ich nur noch den linken.", "", 1.0]]],
	["schlaf", 25.0, 8.0, [[1.0, "a", 1.7, "Psst! Er schläft endlich.", "schnatter", 0.8], [6.5, "tapir", 1.5, "Ich schlafe nicht. Ich denke mit geschlossenen Augen.", "tapir", 0.8], [12.0, "a", 1.7, "Und woran denkst du?", "", 1.0], [15.5, "tapir", 1.5, "An Schlafen.", "tapir", 0.8]]],
	["zauber", 25.0, 4.5, [[1.0, "a", 1.8, "Und jetzt lasse ich diese Banane verschwinden!", "schnatter", 1.0], [7.5, "a", 1.8, "Mampf. Mampf. Ta-daaa!", "biss", 1.0], [11.0, "frosch", 1.0, "Und wo ist sie jetzt?", "quak", 1.0], [14.5, "a", 1.8, "Ein Zauberer verrät nie seine Tricks.", "kicher", 1.0]]]]


static func bauen(w: Node, i: int, f: Dictionary) -> void:
	var main: Node = w.main
	var fk: Node = w.fk
	var n: Node3D = w.node
	match str(SZENEN[i][0]):
		"gaense":
			f.gans = _gans(w)
			for k in 3:
				f["k%d" % k] = {"n": TIER.neu(main, "kueken", n)}
				f["k%d" % k].n.scale = Vector3.ONE * 0.42
				f["k%d" % k]["x"] = 5.4 + k * 0.9
		"igel":
			f.igel = {"n": Node3D.new()}
			n.add_child(f.igel.n)
			fk.teil(f.igel.n, "ecken", "Igel", Vector3.ZERO, 0.0, 0.95)
			for k in 3:
				f["o%d" % k] = fk.teil(n, "fruechte", "Banane", Vector3.ZERO, 0.0, 0.8)
		"chor":
			f.affe = FIG.bauen(main, n, "affe", Vector3(-1.9, 0, -0.5), -PI / 2)
			fk.kiste(f.affe.arm_r, Vector3(0.035, 0.55, 0.035), f.affe.hand + Vector3(0, -0.15, 0), Color(0.93, 0.88, 0.75))
			for k in 3:
				fk.teil(n, "band2", "Pilzhocker", Vector3(0.1 + k * 0.95, 0, 0.5 - 0.25 * k), 0.0, 0.75)
				f["f%d" % k] = {"n": fk.teil(n, "tiere", "Frosch", Vector3(0.1 + k * 0.95, 0.44, 0.5 - 0.25 * k), 0.35, 2.4 - 0.3 * k)}
		"foto":
			f.pfau = {"n": Node3D.new()}
			n.add_child(f.pfau.n)
			f.pfau.n.position = Vector3(1.0, 0, 0.5)
			f.pfau.n.rotation.y = 0.5
			fk.teil(f.pfau.n, "tiere", "Pfau", Vector3.ZERO)
			f.rad = fk.teil(f.pfau.n, "tiere", "PfauRad", Vector3(0, 0.75, 0.35))
			f.affe = FIG.bauen(main, n, "affe", Vector3(-1.9, 0, -0.9), -2.1)
			f.kamera = Node3D.new()
			n.add_child(f.kamera)
			f.kamera.position = Vector3(-1.2, 0, -0.55)
			f.kamera.rotation.y = -2.1
			fk.teil(f.kamera, "team", "Stativ", Vector3.ZERO, 0.0, 0.62)
			fk.kiste(f.kamera, Vector3(0.34, 0.26, 0.2), Vector3(0, 1.15, 0), Color(0.25, 0.22, 0.24))
			fk.rolle(f.kamera, 0.09, 0.16, Vector3(0, 1.15, -0.16), Color(0.55, 0.75, 0.9), 8, Vector3(PI / 2, 0, 0))
		"verstecken":
			f.a = FIG.bauen(main, n, "affe", Vector3(-1.8, 0, 0.2), PI)
			f.b = FIG.bauen(main, n, "affe", Vector3(1.3, 0, 0.0), 0.2, 0)
			for k in 5:  # ein Affe mit Büschel auf dem Kopf ist natürlich ein Busch
				fk.teil(f.b.n, "campdeko", "Randgras", Vector3(cos(k * 1.26) * 0.42, 0, sin(k * 1.26) * 0.42), k, 1.0)
			fk.teil(f.b.kopf, "campdeko", "Randblume", Vector3(0, 0.3, 0), 0.0, 1.0)
		"hut":
			f.m = FIG.bauen(main, n, "holz", Vector3(0, 0, 0), 0.0, 3, "Hut_pflanzer")
			f.eule = {"n": fk.teil(n, "tiere", "Eule", Vector3(1.7, 0.5, 0.1), 0.3, 1.4)}
			fk.teil(n, "band2", "Pilzhocker", Vector3(1.7, 0, 0.1), 0.0, 0.85)
		"ei":
			f.huhn = {"n": Node3D.new()}
			n.add_child(f.huhn.n)
			fk.teil(f.huhn.n, "campdeko", "HuhnWeiss", Vector3.ZERO, 0.0, 1.5)
			f.kopf = fk.teil(f.huhn.n, "campdeko", "HuhnWeissKopf", main.glb_pos("res://models/campdeko.glb", "HuhnWeissKopf") * 1.5, 0.0, 1.5)
			fk.teil(n, "tierhof", "EiNest", Vector3.ZERO, 0.0, 1.0)
			f.ei = fk.teil(n, "tierhof", "Ei0", Vector3(0, 0.12, 0), 0.0, 1.2)
			f.auf = [fk.teil(n, "tierhof", "SchaleU", Vector3(0, 0.12, 0), 0.0, 1.2), fk.teil(n, "tierhof", "SchaleO", Vector3(0.75, 0.05, -0.5), 1.0, 1.2)]
			f.frosch = {"n": fk.teil(n, "tiere", "Frosch", Vector3(0, 0.3, 0), 0.0, 2.2)}
			f.frosch.n.visible = false
			for x in f.auf:
				x.visible = false
		"brot":
			f.baer = {"n": Node3D.new()}
			n.add_child(f.baer.n)
			f.baer.n.position = Vector3(0, 0, 0.75)
			fk.teil(f.baer.n, "dorf", "Waschbaer", Vector3.ZERO, 0.0, 0.85)
			f.arm = fk.teil(f.baer.n, "dorf", "WArm", main.glb_pos("res://models/dorf.glb", "WArm") * 0.85, 0.0, 0.85)
			fk.rolle(n, 0.62, 0.42, Vector3(0, 0.21, -0.35), Color(0.55, 0.36, 0.2), 9)
			fk.rolle(n, 0.54, 0.03, Vector3(0, 0.42, -0.35), Color(0.45, 0.75, 0.9), 9)
			f.brot = fk.teil(n, "dorf", "Brot", Vector3(0, 0.5, -0.35), 0.0, 2.0)
		"torte":
			f.torte = {"n": Node3D.new()}
			n.add_child(f.torte.n)
			w.modell("Torte", Vector3(0, 0.26, 0), f.torte.n, 1.7)
			f.ameisen = []
			for k in 8:
				var a: Node3D = fk.teil(f.torte.n, "tiere", "Ameise", Vector3(cos(k * TAU / 8.0) * 0.42, 0, sin(k * TAU / 8.0) * 0.42), PI / 2, 5.0)
				f.ameisen.append(a)
		"witz":
			f.tukan = FIG.bauen(main, n, "tukan", Vector3(-0.9, 0.5, 0.1), -0.35)
			fk.teil(n, "band2", "Kiste", Vector3(-0.9, 0, 0.1))
			fk.teil(n, "band2", "Mikro", Vector3(-1.1, 0, -0.75), 0.0, 0.95)
			f.frosch = {"n": fk.teil(n, "tiere", "Frosch", Vector3(1.0, 0.0, -0.4), 1.0, 2.8)}
		"zwerg":
			f.z = fk.teil(n, "spass", "Kram_gartenzwerg", Vector3(0, 0, 3.0), 0.0, 2.2)
			f.nah = 0
			f.warte = 1.0
		"angeln":
			f.a = FIG.bauen(main, n, "affe", Vector3(0.9, 0, 0.3), PI / 2, 0, "Hut_pflanzer")
			fk.rolle(n, 0.85, 0.03, Vector3(-1.0, 0.02, 0.1), Color(0.42, 0.68, 0.85), 11)
			f.rute = Node3D.new()
			f.a.arm_r.add_child(f.rute)
			f.rute.position = f.a.hand
			fk.kiste(f.rute, Vector3(0.05, 1.7, 0.05), Vector3(0, -0.75, 0), Color(0.6, 0.42, 0.22))
			f.schnur = fk.kiste(n, Vector3(0.015, 1.0, 0.015), Vector3(-1.0, 0.5, 0.1), Color(0.95, 0.95, 0.95))
			f.fang = fk.teil(n, "items", "stiefel", Vector3(-1.0, 0, 0.1), PI / 2, 0.75)
			f.fang.visible = false
		"schlaf":
			f.matte = Node3D.new()
			n.add_child(f.matte)
			f.matte.position = Vector3(0.7, 0, 0.3)
			fk.teil(f.matte, "campleben159", "TapirNest", Vector3.ZERO, 0.0, 1.1)
			f.tapir = {"n": Node3D.new()}
			f.matte.add_child(f.tapir.n)
			f.tapir.n.position.y = 0.0
			f.tapir.n.rotation.y = 0.9
			fk.teil(f.tapir.n, "campleben159", "Tapir", Vector3.ZERO)
			f.kopf = fk.teil(f.tapir.n, "campleben159", "TapirKopf", Vector3(0, 0.55, -0.34))
			f.a = FIG.bauen(main, n, "affe", Vector3(-0.8, 0, 0.1), -1.2)
		"zauber":
			f.a = FIG.bauen(main, n, "affe", Vector3(-0.5, 0, 0.3), 0.0, 0, "Hut_koehler")
			f.umhang = fk.kiste(f.a.k, Vector3(0.75, 0.75, 0.05), Vector3(0, 0.52, 0.3), Color(0.55, 0.2, 0.6), Vector3(0.25, 0, 0))
			f.banane = fk.teil(n, "fruechte", "Banane", Vector3.ZERO, 0.0, 1.1)
			f.frosch = {"n": fk.teil(n, "tiere", "Frosch", Vector3(1.2, 0, -0.5), 1.1, 2.6)}


static func _gans(w: Node) -> Dictionary:
	var g := Node3D.new()
	w.node.add_child(g)
	var out := {"n": g}
	var t := "campleben159"
	w.fk.teil(g, t, "Gans", Vector3.ZERO)
	out["kopf"] = w.fk.teil(g, t, "GansKopf", Vector3(0, 0.76, -0.3))
	w.fk.teil(g, t, "GansFluegelL", Vector3(-0.27, 0.72, 0))
	w.fk.teil(g, t, "GansFluegelR", Vector3(0.27, 0.72, 0))
	out["beine"] = [w.fk.teil(g, t, "GansBeinL", Vector3(-0.13, 0.4, 0)), w.fk.teil(g, t, "GansBeinR", Vector3(0.13, 0.4, 0))]
	return out


static func lauf(w: Node, i: int, f: Dictionary, t: float, delta: float) -> void:
	var main: Node = w.main
	var o: Vector3 = w.node.global_position
	for z in SZENEN[i][3]:
		if w._einmal(str(z[0]), z[0]):
			w.sagt(f[z[1]], z[2], z[3], 3.4)
			if z[4] != "":
				main.play_sfx(z[4], o, 1.0, z[5])
	match str(SZENEN[i][0]):
		"gaense":  # von rechts nach links quer durchs Bild
			var halt := t > 8.0 and t < 14.8
			f["x"] = float(f.get("x", 4.2)) - (0.0 if halt else 0.85 * delta)
			f.gans.n.position = Vector3(f.x, 0, 0.2)
			f.gans.n.rotation = Vector3(0, lerp_angle(f.gans.n.rotation.y, -0.9 if halt else PI / 2, minf(1.0, delta * 5.0)), 0.0 if halt else sin(t * 9.0) * 0.07)
			f.gans.kopf.rotation.y = sin(t * 2.6) * 0.6 if halt else 0.0
			for k in 2:
				f.gans.beine[k].rotation.x = 0.0 if halt else sin(t * 9.0 + k * PI) * 0.6
			for k in 3:
				var g: Dictionary = f["k%d" % k]
				var soll: float = f.x + 1.1 + k * 0.75
				var traeumt: bool = k == 2 and t > 5.0 and t < 13.0
				var v := 0.0 if traeumt else clampf((g.x - soll) * 3.0, 0.0, 2.8 if k == 2 else 1.4)
				g.x -= v * delta
				g.n.position = Vector3(g.x, 0, 0.2 + (0.25 if traeumt else 0.0))
				g.n.rotation.y = lerp_angle(g.n.rotation.y, 0.3 if traeumt else PI / 2, minf(1.0, delta * 6.0))
				g.n.bewegen(delta, v * 1.6, "futter" if traeumt and t < 11.0 else "")
		"igel":
			var x := 1.6
			for a in [[2.5, 8.0], [10.5, 13.5], [16.0, 18.0]]:
				x -= 0.55 * clampf(t - a[0], 0.0, a[1] - a[0])
			var geht: bool = (t > 2.5 and t < 8.0) or (t > 10.5 and t < 13.5) or (t > 16.0 and t < 18.0)
			var ig: Node3D = f.igel.n
			ig.position = Vector3(x, absf(sin(t * 9.0)) * 0.05 if geht else 0.0, 0)
			ig.rotation.y = lerp_angle(ig.rotation.y, PI / 2 if geht else 0.0, minf(1.0, delta * 6.0))
			for k in 3:  # Bananen auf den Stacheln, zwei fallen herunter
				var b: Node3D = f["o%d" % k]
				var ab: float = [5.0, 12.0, 99.0][k]
				if t < ab:
					b.position = ig.position + Vector3([0.28, -0.25, 0.02][k], 1.02 + 0.12 * (k % 2), 0.12)
					b.rotation = Vector3(0, k * 1.1, 0.2)
				elif w._einmal("b%d" % k, ab):
					main.play_sfx("plumps", o, -8.0, 1.6)
					w.bogen(b, b.global_position, w.node.to_global(Vector3(b.position.x + 0.45, 0.05, -0.35)), 0.4, 0.5)
		"chor":
			f.affe.arm_r.rotation = Vector3(1.9 + sin(t * 5.2) * 0.5, 0, cos(t * 2.6) * 0.4)
			f.affe.arm_l.rotation = Vector3(1.4 - sin(t * 5.2) * 0.4, 0, -0.3)
			f.affe.k.position.y = absf(sin(t * 2.6)) * 0.05
			for k in 3:  # der dritte kommt immer zu spät
				var singt: float = [3.0, 3.6, 5.6][k] if t < 12.5 else [13.5, 14.1, 15.6][k]
				for s in 3:
					var ab: float = singt + s * (0.0 if t < 12.5 and s > 0 else 2.4)
					if w._einmal("q%d_%.1f" % [k, ab], ab):
						main.play_sfx("quak", o, 0.0, [0.8, 1.0, 1.35][k])
						f["h%d" % k] = t
				var u: float = t - float(f.get("h%d" % k, -9.0))
				f["f%d" % k].n.scale = Vector3.ONE * (2.4 - 0.3 * k) * (1.0 + 0.22 * maxf(0.0, sin(minf(u * 6.0, PI))))
		"foto":
			var auf := smoothstep(2.5, 4.0, t) * (1.0 - smoothstep(20.0, 21.5, t))
			f.rad.scale = Vector3(0.12 + 0.88 * auf, 0.3 + 0.7 * auf, 1.0)
			f.pfau.n.rotation.y = 0.5 + sin(t * 1.1) * 0.25 * auf
			f.affe.arm_l.rotation.x = 1.5
			f.affe.arm_r.rotation.x = 1.5 + (sin(t * 8.0) * 0.5 if t < 5.0 else 0.0)
			f.affe.k.rotation.x = -0.12
			for b in [8.6, 15.0, 16.0]:
				if w._einmal("blitz%.1f" % b, b):
					main.play_sfx("kamera", o, 2.0)
					var l := OmniLight3D.new()
					w.node.add_child(l)
					l.position = f.kamera.position + Vector3(0.3, 1.5, 0.3)
					l.omni_range = 7.0
					l.light_energy = 5.0
					l.create_tween().tween_property(l, "light_energy", 0.0, 0.4)
					w.wegwerfen(l, 0.6)
		"verstecken":
			var sucht := t > 4.0
			var weg_ := 0.0
			for a in [[4.5, 1.0], [9.0, 1.0], [12.5, -1.0]]:
				weg_ += a[1] * clampf((t - a[0]) / 1.6, 0.0, 1.0)
			f.a.n.position.x = -1.8 + 1.05 * weg_
			f.a.arm_l.rotation.x = 2.5 if not sucht else sin(t * 5.0) * 0.3
			f.a.arm_r.rotation.x = 2.5 if not sucht else 2.3 if t < 17.0 else 1.2  # erst Augen zu, dann Hand über den Augen
			f.a.n.rotation.y = lerp_angle(f.a.n.rotation.y, PI if not sucht else -PI / 2 if t < 12.5 else 0.2, minf(1.0, delta * 5.0))
			f.a.kopf.rotation.y = sin(t * 2.2) * 0.8 if sucht else 0.0
			f.b.kopf.rotation.y = sin(t * 1.3) * 0.15
			f.b.k.scale.y = 0.82 if t < 21.0 else 1.0
		"hut":
			var sucht := t < 7.5 or t > 15.0
			f.m.arm_l.rotation.x = 1.0 + sin(t * 4.0) * 0.6 if sucht else 0.0
			f.m.arm_r.rotation.x = 1.0 - sin(t * 4.0) * 0.6 if sucht else 2.7
			f.m.kopf.rotation = Vector3(-0.35 if sucht else 0.0, sin(t * 1.8) * 0.7 if sucht else 0.0, 0)
			f.m.n.rotation.y = sin(t * 0.9) * 0.6 if sucht else lerp_angle(f.m.n.rotation.y, -0.7, minf(1.0, delta * 4.0))
			f.eule.n.rotation.y = 0.3 + sin(t * 0.8) * 0.4
		"ei":
			var h: Node3D = f.huhn.n
			f.kopf.rotation.x = maxf(0.0, sin(t * 5.0)) * 0.3
			if t < 5.0:
				h.position = Vector3(0, 0.42 + absf(sin(t * 9.0)) * 0.05 * t, 0)
			elif w._einmal("hopp", 5.0):
				main.play_sfx("huhn", o, 3.0, 1.2)
				w.bogen(h, h.global_position, w.node.to_global(Vector3(-1.15, 0, -0.2)), 0.9, 0.7)
			elif t > 6.0:
				h.rotation.y = lerp_angle(h.rotation.y, -1.2, minf(1.0, delta * 4.0))
			f.ei.rotation.z = sin(t * 26.0) * 0.16 * smoothstep(6.5, 9.0, t)
			if w._einmal("knack", 9.2):
				main.play_sfx("knack", o, 2.0, 1.4)
				f.ei.visible = false
				f.frosch.n.visible = true
				for x in f.auf:
					x.visible = true
				main.chips(o + Vector3(0, 0.6, 0), Color(0.95, 0.92, 0.82), 14)
			f.frosch.n.position.y = 0.3 + (absf(sin(t * 5.0)) * 0.35 if t > 16.5 and t < 20.0 else 0.0)
		"brot":
			f.arm.rotation.x = 0.5 + sin(t * 7.0) * 0.35 if t < 13.0 else 0.0
			f.brot.scale = Vector3.ONE * maxf(0.01, 2.0 * (1.0 - smoothstep(3.0, 13.0, t)))
			f.brot.position.x = sin(t * 7.0) * 0.14
			f.brot.visible = t < 13.0
			f.baer.n.rotation.x = -0.06 if t < 13.0 else 0.0
			f.baer.n.rotation.y = 0.0 if t < 13.5 else sin(t * 1.6) * 0.5
			if t < 13.0 and w._einmal("s%d" % int(t / 1.6), 0.0):
				main.play_sfx("spritz", o, -10.0, 1.4)
				main.chips(o + Vector3(0, 0.6, -0.3), Color(0.7, 0.88, 1.0), 5)
		"torte":
			var ruck := fposmod(t, 1.2) / 1.2
			f.torte.n.position = Vector3(2.6 - 5.2 * (floorf(t / 1.2) + smoothstep(0.0, 0.5, ruck)) * 1.2 / 24.0, 0.05 * sin(ruck * PI), 0)
			f.torte.n.rotation.z = sin(t * 5.2) * 0.05
			for k in f.ameisen.size():
				f.ameisen[k].position.y = absf(sin(t * 12.0 + k)) * 0.03
		"witz":
			var lacht := t > 18.5
			f.tukan.arm_l.rotation.z = -0.5 * absf(sin(t * 5.0)) if t < 6.5 or (t > 13.0 and t < 17.0) else 0.0
			f.tukan.arm_r.rotation.z = -f.tukan.arm_l.rotation.z
			f.tukan.kopf.rotation.y = sin(t * 1.7) * 0.3
			f.frosch.n.position.y = absf(sin(t * 9.0)) * 0.4 if lacht and t < 24.0 else 0.0
			f.frosch.n.rotation.z = sin(t * 9.0) * 0.3 if lacht and t < 24.0 else 0.0
		"zwerg":  # rührt sich nur, wenn man nicht hinsieht
			var lp: Node = main.local_player
			var zp: Vector3 = f.z.global_position
			var hin: Vector3 = main._flat(lp.global_position) - main._flat(zp)
			var schaut: bool = lp.cam != null and (-lp.cam.global_basis.z).dot((zp + Vector3(0, 0.5, 0) - lp.cam.global_position).normalized()) > 0.6
			f.warte = f.warte - delta if not schaut else 0.7
			if f.warte <= 0.0 and hin.length() > 2.0:
				f.warte = 0.9
				f.nah += 1
				var neu: Vector3 = zp + hin.normalized() * minf(1.6, hin.length() - 1.6)
				if main._trees_near(neu, 0.5).is_empty() and neu.distance_to(o) < 24.0:
					f.z.global_position = neu
					f.z.global_rotation.y = atan2(-hin.x, -hin.z)
					main.play_sfx("step_gras", neu, -4.0, 1.5)
			if schaut and int(f.nah) >= 2 and w._einmal("ertappt", 0.0):
				w.sagt({"n": f.z}, 0.62, "Ich bin nur Deko.", 3.5)
				main.play_sfx("kicher", zp, -4.0, 1.7)
		"angeln":
			var zieht := smoothstep(7.0, 8.0, t) * (1.0 - smoothstep(10.6, 11.0, t))
			f.a.arm_l.rotation.x = 1.3
			f.a.arm_r.rotation.x = 1.55 + sin(t * 14.0) * 0.12 * zieht
			f.rute.rotation.x = 0.75 + 0.35 * zieht
			f.a.k.rotation.x = 0.25 * zieht
			f.a.n.position.x = 0.9 + sin(t * 11.0) * 0.05 * zieht
			f.schnur.visible = t < 10.8
			if w._einmal("raus", 10.8):
				main.play_sfx("platsch", o, 2.0)
				main.chips(w.node.to_global(Vector3(-1.0, 0.3, 0.1)), Color(0.7, 0.88, 1.0), 20)
				f.fang.visible = true
				w.bogen(f.fang, w.node.to_global(Vector3(-1.0, 0, 0.1)), w.node.to_global(Vector3(-0.2, 0.0, -0.8)), 1.6, 0.8)
		"schlaf":
			var wach := t > 6.5 and t < 10.5 or t > 15.5 and t < 18.5
			f.tapir.n.position.y = -0.16 + sin(t * 1.6) * 0.02
			f.kopf.rotation.x = lerpf(f.kopf.rotation.x, 0.1 if wach else -0.55, minf(1.0, delta * 3.0))
			f.matte.rotation.z = sin(t * 1.6) * 0.03
			f.a.arm_r.rotation.x = 1.2 + sin(t * 1.6) * 0.25
			f.a.arm_l.rotation.x = 2.3 if t < 4.5 else 0.2  # Finger auf dem Mund
			if not wach and w._einmal("z%d" % int(t / 3.5), 0.0):
				main.float_text(f.matte.global_position + Vector3(0, 1.0, 0), "z Z z", Color(0.95, 0.97, 1.0), 40)
				main.play_sfx("gast_schnarch", o, -10.0, 1.3)
		"zauber":
			f.a.arm_l.rotation = Vector3(1.9 + sin(t * 6.0) * 0.4, 0, -0.4) if t < 6.0 else Vector3(2.6 if t < 11.0 else 0.0, 0, -0.5)
			f.a.arm_r.rotation.x = 1.6 if t < 5.4 else 2.3 if t < 7.4 else 2.6 if t < 11.0 else 0.0
			f.umhang.rotation.x = 0.25 + sin(t * 2.4) * 0.1
			f.banane.visible = t < 7.2
			f.banane.global_position = f.a.arm_r.global_transform * (f.a.hand + Vector3(0, -0.12, 0))
			if w._einmal("puff", 7.2):
				main.chips(f.a.n.global_position + Vector3(0, 1.0, -0.4), Color(0.8, 0.6, 1.0), 20)
			f.frosch.n.position.y = absf(sin(t * 7.0)) * 0.25 if t > 7.6 and t < 10.0 else 0.0
