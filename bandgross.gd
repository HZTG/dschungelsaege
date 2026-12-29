extends "res://spassort.gd"
## Runde 219: "Eine größere Bühne". Ab Zone 3 steht am Lagerfeuer vor der Bühne der Bauplan, und das Camp schwärmt davon (gerede.gd).
## Die erste Stufe ist billig und geht sofort. Danach hat das Bibber-Ei (riesenei.gd) Vorrang, die anderen vier kommen, wenn es geschlüpft ist.
## Jeder darf jederzeit etwas dazulegen (Geld aus der gemeinsamen Kasse), jedes Mal liegt ein Balken mehr auf dem Stapel. Sind acht beisammen, baut Fritz
## die nächste von fünf Stufen, und die sieht man im ganzen Camp: zwei Türme, das große Dach mit dem Namen der Band, die Boxenwand, die Riesen-Gitarre
## und zuletzt zwei hölzerne Affen mit Becken. Je Stufe kommen mehr Tiere ins Publikum, und im Hut liegt etwas mehr.
## Alles hängt am Konzert-Bogen (dorf.gd). Stand: main.prog.bandgross {s: Stufen, o: Balken, tag: 1 = Plan angesagt, 2 = nach dem Ei angesagt, wer: letzter Name, w: {Name: Balken}}

const BK := preload("res://baukasten.gd")
const JE := 8
const AB_ZONE := 3
const PREIS := 50.0             # x Holzwert je Balken
const PREIS_ERST := 20.0        # für die erste Stufe: zusammen etwa ein Zehntel von einer neuen Zone
const MEHR := 0.03              # so viel mehr Trinkgeld je Stufe
const ORT := Vector3(1.4, 0, 6.2)   # vom Lagerfeuer aus, am Weg zur Bühne
const PLATZ := AABB(Vector3(-1.1, 0, -0.9), Vector3(2.2, 2.3, 1.7))
const STUFEN := [
	["Zwei Türme", "Zwei Türme aus Balken stehen neben der Bühne, mit Lampen bis ganz oben. Die Wespen haben schon gefragt, was die Miete kostet."],
	["Das große Dach", "Die Bühne hat ein Dach, und darauf steht groß euer Name. Fritz ist beim Aufhängen nur zweimal heruntergefallen."],
	["Die Boxenwand", "Acht riesige Boxen! Der Bürgermeister von nebenan hat angerufen. Man hat ihn nicht verstanden."],
	["Die Riesen-Gitarre", "Auf dem Dach schwingt eine Gitarre, so groß wie ein Boot. Nebenbei ist sie eine Axt."],
	["Die Becken-Affen", "Oben auf den Türmen sitzen zwei hölzerne Affen und hauen im Takt auf die Becken. Größer geht es nicht!"]]
const TURM_X := 4.38
const TURM_Z := 0.45

static var netz_da := {}

var tafel: Label3D
var stapel: MeshInstance3D
var bogen: Node3D
var gebaut := 0
var balken := -1
var teile: Array = []           # je Stufe ein Knoten
var gitarre: Node3D
var arme: Array = []
var acc := 0.0
var war_da := false


func daten() -> Dictionary:
	return {"s": 0, "o": 0, "tag": 0, "wer": "", "w": {}}.merged(main.prog.get("bandgross", {}), true).duplicate(true)


func stufe() -> int:
	return clampi(int(main.prog.get("bandgross", {}).get("s", 0)), 0, STUFEN.size())


func offen() -> bool:
	return alle or fk.bandheld.offen() and int(main.unlocked_zone) >= AB_ZONE


## Nach der ersten Stufe ist erst das Ei dran: ein großes Ziel nach dem anderen
func darf() -> bool:
	return stufe() == 0 or fk.riesenei.geschluepft()


func preis() -> float:
	return maxf(100.0, snappedf(fk.preis(PREIS_ERST if stufe() == 0 else PREIS), 10.0))


## bandhut.gd
func mal() -> float:
	return 1.0 + MEHR * stufe()


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_balken() -> void:
	if multiplayer.is_server():
		dazulegen(main._sender())


func dazulegen(s: int) -> bool:
	if main._player(s) == null or not offen() or not darf() or stufe() >= STUFEN.size():
		return false
	var g := preis()
	if main.money < g:
		main._tell(s, main.geld_fehlt(g))
		return false
	main.money -= g
	var d := daten()
	var nm: String = main._pname(s)
	d.w[nm] = int(d.w.get(nm, 0)) + 1
	d.wer = nm
	d.o = int(d.o) + 1
	var fertig: bool = int(d.o) >= JE
	if fertig:
		d.o = 0
		d.s = int(d.s) + 1
	main.prog["bandgross"] = d
	if fertig:
		var l: Array = d.w.keys()
		l.sort_custom(func(a, b): return int(d.w[a]) > int(d.w[b]))
		main._send_team(0, "%s: %s" % [STUFEN[d.s - 1][0], STUFEN[d.s - 1][1]])
		if d.s >= STUFEN.size():
			main._send_team(0, "Die größte Bühne im ganzen Wald ist fertig! Bezahlt haben sie: %s." % ", ".join(l.slice(0, 6).map(func(n): return "%s (%d)" % [n, d.w[n]])))
	else:
		main._send_team(0, "")
	gelegt.rpc(int(d.s), int(d.o), fertig)
	return true


func _host() -> void:
	if not offen():
		return
	var d := daten()
	var ei: bool = fk.riesenei.geschluepft()
	if int(d.tag) >= (2 if ei else 1):
		return
	d.tag = 2 if ei else 1
	main.prog["bandgross"] = d
	main._send_team(0, "Das Ei ist geschlüpft, und Fritz hat schon wieder einen Plan: Die Bühne soll noch größer werden! Der Bauplan steht am Lagerfeuer." if ei else "Fritz träumt von einer größeren Bühne! Sein Bauplan steht am Lagerfeuer vor der Bühne. Legt zusammen!")


## Was die Leute im Camp dazu sagen (gerede.gd), schon übersetzt
func saetze() -> Array:
	if not offen() or stufe() >= STUFEN.size():
		return []
	var l := ["Eine Bühne mit zwei Türmen! Fritz malt sie überall hin. Gestern sogar auf mein Brot.", "Legt doch mal einen Balken für die Bühne dazu. Ich würde ja, aber ich habe zwei linke Pfoten.", "Wenn die größere Bühne steht, stelle ich mich ganz nach vorn. Und singe mit. Ihr wurdet gewarnt."]
	if stufe() > 0:
		l = ["Habt ihr die Türme an der Bühne gesehen? Ich wohne jetzt im linken.", "Die Bühne soll noch viel größer werden. Aber erst muss das Ei in Zone 9 schlüpfen, sagt Fritz."] if not darf() else ["Fritz will die Bühne noch größer bauen. Bald braucht sie eine eigene Postleitzahl."]
	return l.map(func(t): return tr(t))


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func gelegt(s: int, o: int, fertig: bool) -> void:
	if headless or node == null:
		return
	main.play_sfx("st_holz" if main.sfx.has("st_holz") else "holzblock", node.global_position, 0.0, 0.7)
	main.chips(node.global_position + Vector3(0, 1.0, 0), Color(0.8, 0.58, 0.32), 12)
	if fertig:
		main.play_sfx("hammer", node.global_position, 0.0)
	_stand(s, o)
	if main.overlay_kind == "fk_" + str(name):
		main._fill_overlay()


func bauen() -> void:
	node = Node3D.new()
	node.name = "BuehnenPlan"
	main.add_child(node)
	var p: Vector3 = main.FIRE_POS + ORT
	node.position = Vector3(p.x, main._ground_y(p, main.FIRE_POS.y), p.z)
	node.rotation.y = atan2(ORT.x, ORT.z)
	if headless:
		return
	var b := BK.new(21)
	for x in [-0.85, 0.85]:
		b.rohr([Vector3(x, 0, 0.2), Vector3(x, 2.15, 0.2)], [0.07, 0.06], 6, BK.f("7a4a28"))
	b.kiste(Vector3(0, 1.4, 0.2), Vector3(1.8, 1.25, 0.07), BK.f("3f74b0"))   # eine Blaupause
	b.kiste(Vector3(0, 2.13, 0.16), Vector3(2.05, 0.1, 0.34), BK.f("8a5a34"), Vector3(0.12, 0, 0))
	for l in [[-0.5, 1.2, 0.03, 0.62], [0.5, 1.2, 0.03, 0.62], [0.0, 1.53, 1.1, 0.03], [0.0, 0.9, 1.24, 0.03], [0.0, 1.08, 0.7, 0.03]]:   # gezeichnete Bühne
		b.kiste(Vector3(l[0], l[1] - 0.06, 0.155), Vector3(l[2], l[3], 0.012), BK.f("dfeaf6"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("BuehnenPlan", main.zonen.blick_stoff)
	mi.visibility_range_end = 60.0
	node.add_child(mi)
	tafel = fk.schild(node, "", Vector3(0, 1.85, 0.15), 34, Color(1.0, 0.96, 0.85))
	tafel.pixel_size = 0.003
	tafel.visibility_range_end = 26.0
	stapel = MeshInstance3D.new()
	stapel.position = Vector3(0, 0, -0.42)
	stapel.visibility_range_end = 60.0
	node.add_child(stapel)
	fk.kollision(node, [[Vector3(1.9, 2.1, 0.3), Vector3(0, 1.05, 0.2)]])


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or fk.riesenei == null or node == null:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		if multiplayer.is_server():
			_host()
		node.visible = offen()
		if not headless:
			_stand(stufe(), int(daten().o))
	if headless or gebaut < 4 or bogen == null or main.local_player == null or main.local_player.global_position.distance_to(bogen.global_position) > 80.0:
		return
	var laeuft: bool = main.juke.playing and not main.juke.auto and not main.band_pause()
	var p: float = main.juke.puls() if laeuft else Time.get_ticks_msec() * 0.0003
	if gitarre:
		gitarre.rotation = Vector3(0, 0.16 * sin(p * PI * 0.25), 0.32 + 0.12 * sin(p * PI * 0.5))
	for i in arme.size():   # die Becken gehen auf jeden zweiten Schlag zusammen
		var auf := absf(sin(p * PI * 0.5)) if laeuft else 0.6
		arme[i].rotation.y = (1.0 if i % 2 == 0 else -1.0) * 0.75 * auf


## Tafel, Stapel und Stufen so, wie es gerade steht
func _stand(s: int, o: int) -> void:
	if bogen == null or not is_instance_valid(bogen):
		bogen = fk.konzert.bogen_knoten()
	if o != balken:
		balken = o
		var b := BK.new(5)
		for i in o:
			var lage := i / 3
			b.kiste(Vector3(0.0 if lage % 2 == 0 else (i % 3 - 1) * 0.5, 0.09 + lage * 0.17, (i % 3 - 1) * 0.2 if lage % 2 == 0 else 0.0), Vector3(1.7, 0.15, 0.16) if lage % 2 == 0 else Vector3(0.16, 0.15, 0.62), BK.f("c08a50" if i % 2 == 0 else "b07a42"))
		if o > 0:
			stapel.mesh = b.mesh("Balken", main.zonen.blick_stoff)
		stapel.visible = o > 0
	tafel.text = tr("Eine größere Bühne") + "\n" + (tr("Erst schlüpft das Bibber-Ei!") if not darf() and s < STUFEN.size() else tr("Fertig!") if s >= STUFEN.size() else "%d / %d" % [o, JE])
	while gebaut < s and bogen:
		var n := _stufe_bauen(gebaut)
		gebaut += 1
		if war_da:
			n.position.y = 7.0
			n.create_tween().tween_property(n, "position:y", 0.0, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			main.confetti_at(bogen.global_position + Vector3(0, 4.0, 0))
			main.play_sfx("fanfare", bogen.global_position, -2.0)
			main.play_sfx("bumm", bogen.global_position, -4.0)
	war_da = true


# ---------------------------------------------------------------- Die fünf Stufen

func _teil(b: RefCounted, nm: String, an: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	if not netz_da.has(nm):
		netz_da[nm] = b.mesh(nm, main.zonen.blick_stoff)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = netz_da[nm]
	mi.position = p
	mi.visibility_range_end = 170.0
	an.add_child(mi)
	return mi


func _stufe_bauen(i: int) -> Node3D:
	var n := Node3D.new()
	n.name = "GrosseBuehne%d" % i
	bogen.add_child(n)
	var b := BK.new(30 + i)
	var holz := BK.f("a8743f")
	var dunkel := BK.f("6b4326")
	match i:
		0:
			for s in [-1.0, 1.0]:
				var m := Vector3(s * TURM_X, 0, TURM_Z)
				b.kiste(m + Vector3(0, 0.1, 0), Vector3(0.62, 0.2, 0.62), BK.f("8c8f96"))
				for x in [-0.2, 0.2]:
					for z in [-0.2, 0.2]:
						b.kiste(m + Vector3(x, 4.6, z), Vector3(0.08, 8.9, 0.08), holz)
				for k in 11:
					var y := 0.5 + k * 0.84
					for e in [[Vector3(0, y, -0.2), Vector3(0.44, 0.06, 0.06)], [Vector3(0, y, 0.2), Vector3(0.44, 0.06, 0.06)], [Vector3(-0.2, y, 0), Vector3(0.06, 0.06, 0.44)], [Vector3(0.2, y, 0), Vector3(0.06, 0.06, 0.44)]]:
						b.kiste(m + e[0], e[1], dunkel)
					if k < 10:
						for z in [-0.2, 0.2]:
							b.kiste(m + Vector3(0, y + 0.42, z), Vector3(0.05, 0.92, 0.04), dunkel, Vector3(0, 0, 0.44 if k % 2 == 0 else -0.44))
				for k in 5:   # Lampen, sie leuchten von selbst und kosten kein Licht
					b.kiste(m + Vector3(0, 2.6 + k * 1.45, -0.3), Vector3(0.3, 0.3, 0.16), BK.f("2c2a30"))
					b.kugel(m + Vector3(0, 2.6 + k * 1.45, -0.38), 0.11, BK.f(["ffd34a", "ff6a5a", "6ad8ff", "9aff7a", "ff8ae0"][k], true), 6, 4)
			_teil(b, "GrosseTuerme", n)
			fk.kollision(n, [[Vector3(0.6, 9.0, 0.6), Vector3(-TURM_X, 4.5, TURM_Z)], [Vector3(0.6, 9.0, 0.6), Vector3(TURM_X, 4.5, TURM_Z)]])
		1:
			for y in [8.95, 9.35]:
				for z in [0.25, 0.65]:
					b.kiste(Vector3(0, y, z), Vector3(TURM_X * 2.0 + 0.6, 0.09, 0.09), holz)
			for k in 15:
				b.kiste(Vector3(-4.2 + k * 0.6, 9.15, 0.25), Vector3(0.05, 0.62, 0.04), dunkel, Vector3(0, 0, 0.75 if k % 2 == 0 else -0.75))
			for k in 12:   # gestreiftes Dach, nach hinten abwärts
				var x := -4.4 + (k + 0.5) * 8.8 / 12.0
				b.viereck(Vector3(x - 0.37, 9.42, 0.1), Vector3(x + 0.37, 9.42, 0.1), Vector3(x + 0.37, 8.5, 3.0), Vector3(x - 0.37, 8.5, 3.0), BK.f("c8362f" if k % 2 == 0 else "f3e3bd"), Vector3(x, 0, 1.5))
				b.viereck(Vector3(x - 0.37, 9.39, 0.1), Vector3(x + 0.37, 9.39, 0.1), Vector3(x + 0.37, 8.47, 3.0), Vector3(x - 0.37, 8.47, 3.0), BK.f("8a2620" if k % 2 == 0 else "b9ab86"), Vector3(x, 30, 1.5))
				b.kiste(Vector3(x, 9.28, 0.06), Vector3(0.6, 0.3, 0.05), BK.f("c8362f" if k % 2 == 0 else "f3e3bd"), Vector3.ZERO, 1.1)
			b.kiste(Vector3(0, 10.1, 0.1), Vector3(6.6, 1.15, 0.14), BK.f("5a2f7a"))
			for k in 24:   # Lauflichter um den Namen
				var u := k / 24.0
				var q := Vector3(-3.3 + 6.6 * u * 2.0, 10.68, 0.0) if u < 0.5 else Vector3(3.3 - 6.6 * (u - 0.5) * 2.0, 9.52, 0.0)
				b.kugel(q, 0.07, BK.f("ffd86a", true), 5, 3)
			_teil(b, "GrossesDach", n)
			var l: Label3D = fk.schild(n, "", Vector3(0, 10.1, 0.0), 130, Color(1.0, 0.86, 0.4))
			l.visibility_range_end = 130.0
			fk.bandname.schild(l, 6.2)
		2:
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(s * 5.15, 7.85, TURM_Z), Vector3(1.2, 0.1, 0.16), dunkel)
				for k in 4:
					var m := Vector3(s * 5.15, 3.75 + k * 1.02, TURM_Z)
					b.kiste(m, Vector3(1.02, 0.98, 0.8), BK.f("2b2830"))
					b.kugel(m + Vector3(0, -0.1, -0.4), 0.34, BK.f("4a4650"), 10, 4, Vector3(1, 1, 0.22))
					b.kugel(m + Vector3(0, -0.1, -0.46), 0.15, BK.f(["ff9a3c", "ffd34a"][k % 2]), 8, 4, Vector3(1, 1, 0.4))
					b.kugel(m + Vector3(0.3 * s, 0.34, -0.4), 0.1, BK.f("c9d0d8"), 7, 3, Vector3(1, 1, 0.4))
			_teil(b, "GrosseBoxen", n)
		3:
			gitarre = Node3D.new()
			gitarre.position = Vector3(0, 12.3, 0.45)
			n.add_child(gitarre)
			b.rohr([Vector3(0, -1.7, 0), Vector3(0, 0.2, 0)], [0.1, 0.1], 6, BK.f("6b3f22"))
			b.kugel(Vector3(0, -0.6, 0), 0.72, BK.f("e0702c"), 10, 5, Vector3(1, 0.85, 0.3))
			b.kugel(Vector3(0, 0.15, 0), 0.55, BK.f("e0702c"), 10, 5, Vector3(1, 0.8, 0.3))
			b.kugel(Vector3(0, -0.3, -0.2), 0.24, BK.f("2a1a14"), 9, 3, Vector3(1, 1, 0.2))
			b.kiste(Vector3(0, 1.2, 0), Vector3(0.2, 2.0, 0.12), BK.f("6b3f22"))
			for x in [-1.0, 1.0]:   # das obere Ende ist eine Axt
				b.scheibe([Vector2(0.05, 1.75), Vector2(0.55, 1.45), Vector2(0.8, 1.9), Vector2(0.75, 2.4), Vector2(0.5, 2.75), Vector2(0.05, 2.35)].map(func(q): return q), 0.14, BK.f("c9d0d8"), 0.0) if x > 0.0 else b.kiste(Vector3(0, 2.05, 0), Vector3(0.3, 0.7, 0.2), BK.f("4a4650"))
			for x in [-0.06, 0.0, 0.06]:
				b.kiste(Vector3(x, 0.7, -0.16), Vector3(0.018, 2.9, 0.02), BK.f("ffe9a0", true))
			var mi := _teil(b, "RiesenGitarre", gitarre)
			mi.position = Vector3(0, 0.2, 0)
			var st := BK.new(2)
			st.rohr([Vector3(0, 9.3, 0.45), Vector3(0, 11.2, 0.45)], [0.14, 0.1], 6, dunkel)
			_teil(st, "GitarrenMast", n)
		4:
			for s in [-1.0, 1.0]:
				var fell := BK.f("9a6238")
				var m := Vector3(s * TURM_X, 9.45, TURM_Z)
				b.kiste(m, Vector3(0.9, 0.12, 0.9), dunkel)
				b.kugel(m + Vector3(0, 0.62, 0), 0.46, fell, 9, 5, Vector3(1, 1.15, 0.9))
				b.kugel(m + Vector3(0, 0.55, -0.22), 0.32, BK.f("d9ac77"), 8, 4)
				b.kugel(m + Vector3(0, 1.4, 0), 0.4, fell, 9, 5)
				b.kugel(m + Vector3(0, 1.33, -0.2), 0.28, BK.f("d9ac77"), 8, 4)
				b.kiste(m + Vector3(0, 1.2, -0.46), Vector3(0.26, 0.05, 0.05), BK.f("6b2f22"))
				b.rohr([m + Vector3(0, 1.62, 0), m + Vector3(0, 1.8, 0), m + Vector3(0, 1.95, 0)], [0.36, 0.3, 0.05], 8, BK.f("c8362f"))
				for x in [-1.0, 1.0]:
					b.kugel(m + Vector3(x * 0.42, 1.42, 0), 0.14, BK.f("d9ac77"), 7, 4, Vector3(0.5, 1, 1))
					b.auge(m + Vector3(x * 0.14, 1.5, -0.33), 0.085)
					b.rohr([m + Vector3(x * 0.24, 0.3, -0.2), m + Vector3(x * 0.4, 0.12, -0.5), m + Vector3(x * 0.4, 0.1, -0.68)], [0.14, 0.12, 0.13], 6, fell)
				for x in [1.0, -1.0]:
					var a := Node3D.new()
					a.position = m + Vector3(x * 0.4, 0.95, 0)
					n.add_child(a)
					arme.append(a)
					var ar := BK.new(6)
					ar.rohr([Vector3.ZERO, Vector3(-x * 0.02, -0.1, -0.35), Vector3(-x * 0.26, 0.0, -0.72)], [0.12, 0.1, 0.09], 6, fell)
					ar.kugel(Vector3(-x * 0.32, 0.0, -0.76), 0.36, BK.f("ffce3a"), 10, 4, Vector3(0.12, 1, 1))
					_teil(ar, "BeckenArm%s" % ("R" if x > 0.0 else "L"), a)
			_teil(b, "BeckenAffen", n)
	return n


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if not node or not node.visible or not fk.schaut(node.global_transform * Vector3(0, 1.3, 0.1), 3.6, 0.8):
		return []
	var wiesel: Node3D = fk.bandmanager.node   # wer den Manager ansieht, will nicht den Bauplan
	return [] if wiesel.visible and fk.nah(wiesel, 12.0) and main.interact.blick(wiesel.global_position + Vector3(0, 1.2, 0)) > main.interact.blick(node.global_transform * Vector3(0, 1.3, 0.1), self) else ["plan"]


func prompt(_t: Array) -> String:
	return "[E] Bauplan für die größere Bühne"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "EINE GRÖSSERE BÜHNE"
	var s := stufe()
	var d := daten()
	if s >= STUFEN.size():
		g.hinweis(o, "Die größte Bühne im ganzen Wald steht. Und ihr habt sie bezahlt!")
	elif not darf():
		g.hinweis(o, "Ein großes Ziel nach dem anderen: Erst muss das Bibber-Ei in Zone 9 schlüpfen. Dann baut Fritz weiter.")
	else:
		g.hinweis(o, "Alle sparen zusammen. Jeder Balken kostet etwas aus der gemeinsamen Kasse, und acht Balken sind eine Stufe.")
		var p := preis()
		g.kachel(o, "band", g.GOLD, tr("Stufe %d: %s") % [s + 1, tr(STUFEN[s][0])], tr("%d von %d Balken liegen bereit. Ein Balken kostet %s Geld.") % [int(d.o), JE, main.fmt(p)], [["Einen Balken dazulegen", main.money >= p, func(): req_balken.rpc_id(1)]], "card_max", -1, true)
		g.balken(o, float(d.o), JE)
	var ra: GridContainer = g.raster(o)
	for i in STUFEN.size():
		g.kachel(ra, "f_stern" if i < s else "f_wappen", g.GOLD, STUFEN[i][0], STUFEN[i][1] if i < s else "Das kommt noch.", [], "card_max" if i < s else "card_off")
	if not d.w.is_empty():
		var l: Array = d.w.keys()
		l.sort_custom(func(a, b): return int(d.w[a]) > int(d.w[b]))
		g.hinweis(o, tr("Bezahlt haben: %s") % ", ".join(l.slice(0, 8).map(func(n): return "%s (%d)" % [main.SPRACHE.verdecken(str(n)), int(d.w[n])])))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var merk := [main.prog.get("bandgross"), main.prog.get("riesenei"), main.money, main.unlocked_zone]
	var ich: int = main._my_id()
	main.unlocked_zone = AB_ZONE
	main.prog.erase("bandgross")
	main.prog.erase("riesenei")
	main.money = 1.0e12
	_host()
	if int(daten().tag) != 1:
		f.append("bandgross: keine Ansage in Zone 3")
	for i in JE + 1:
		dazulegen(ich)
	if stufe() != 1 or darf() or int(daten().o) != 0 or saetze().is_empty():
		f.append("bandgross: vor dem Ei geht genau eine Stufe (%s)" % [daten()])
	main.prog["riesenei"] = {"da": 1}
	_host()
	if int(daten().tag) != 2:
		f.append("bandgross: keine Ansage nach dem Ei")
	main.prog.erase("bandgross")
	main.money = 1.0e12
	var g := preis()
	if dazulegen(987654) or not dazulegen(ich) or absf(main.money - 1.0e12 + g) > 1.0 or int(daten().o) != 1:
		f.append("bandgross: der erste Balken %s" % [daten()])
	for i in JE * STUFEN.size() + 3:
		dazulegen(ich)
	if stufe() != STUFEN.size() or int(daten().w[main._pname(ich)]) != JE * STUFEN.size() or int(daten().o) != 0:
		f.append("bandgross: fertig ist %s" % [daten()])
	main.money = 0.0
	main.prog["bandgross"] = {"s": 1, "o": 2}
	if dazulegen(ich):
		f.append("bandgross: baut ohne Geld")
	main.money = merk[2]
	main.unlocked_zone = merk[3]
	for e in [["bandgross", merk[0]], ["riesenei", merk[1]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func posen() -> void:
	main.shot_posen.append(["gb_buehne", func():
		main.day_time = 0.45
		main.prog["riesenei"] = {"da": 1}
		main.prog["bandname"] = "Donnerdackel"
		main.prog["bandgross"] = {"s": 5, "o": 5, "tag": 1, "wer": "", "w": {"Mia": 21, "Ben": 14}}
		main.unlocked_zone = 9
		_stand(5, 5)
		var a: Transform3D = main.dorf.anker_xf()
		fk.konzert._kamera(a * Vector3(-9.0, 4.2, -5.0), a * Vector3(8.0, 5.8, 0))
		await get_tree().create_timer(2.0).timeout])
	main.shot_posen.append(["gb_plan", func():
		main.prog["bandgross"] = {"s": 2, "o": 5, "tag": 1, "wer": "", "w": {"Mia": 12, "Ben": 9}}
		_stand(2, 5)
		var x := node.global_transform
		fk.konzert._kamera(x * Vector3(1.8, 2.0, -4.2), x * Vector3(0.3, 1.1, 0))
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["gb_vorplatz", func():   # Bauplan und Manager von dort, wo man wirklich steht
		main.local_player.cam.make_current()
		var wiesel: Node3D = fk.bandmanager.node
		wiesel.visible = true
		main._pose(main._flat(main.FIRE_POS) + Vector3(-1.6, 0.1, 9.4), wiesel.global_position + Vector3(0, 1.2, 0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["gb_fenster", func():
		await fk.zeig_fenster(self)])
