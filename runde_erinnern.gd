extends RefCounted
## Neue Runde: drei Orte, die sich an die Runde davor erinnern. Es gibt sie erst ab Runde 2, jede Runde in anderen Zonen (runde_orte.gd).
## Was sie wissen, steht in runde_gedaechtnis.gd. Modelle: art/runde2.py. Einmal je Camp-Tag gibt es an jedem eine Kleinigkeit.

const MODELLE := "res://models/runde2.glb"
const G := preload("res://runde_gedaechtnis.gd")
const FIGUREN := preload("res://figuren.gd")


class Grund extends "res://runde_basis.gd":
	func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
		var mi := modell(MODELLE, mesh, pos, ry, eltern)
		mi.material_override = main.zonen.blick_stoff
		return mi

	## Feste Schrift nach vorne. name = steht genau so da, wie es die Spieler geschrieben haben
	func schrift(text: String, pos: Vector3, size: int, ist_name := false, ry := PI, eltern: Node3D = null) -> Label3D:
		var l: Label3D = main.draussen.schild(main.SPRACHE.verdecken(text) if ist_name else text, eltern if eltern else node, pos, size, Color(0.28, 0.16, 0.07), ry)
		l.set_meta("schrift_frei", true)
		l.visibility_range_end = 40.0
		if ist_name:
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		return l

	## Die Runde davor. Auch ohne Eintrag (Kontrollbilder) steht etwas da
	func damals() -> Dictionary:
		var e: Dictionary = G.von(main)
		return e if not e.is_empty() else {"nr": 1, "w": main._pname(1), "h": 0.0, "b": 0, "l": [[main._pname(1), 0, 0, 0, 0, 0, 0]], "tag": 0}


# ================================================================ Euer altes Lager

class Altlager extends Grund:
	## Das Zelt vom Anfang der letzten Runde, vom Moos geholt. Dreimal kratzen: Lagerschild, Baumscheibe mit Zahlen und die Figuren,
	## die Affen von euch geschnitzt haben. Die Figuren drehen sich zu dir um, aber nur, wenn du gerade nicht hinschaust.
	const MOOS := [Vector3(-2.65, 1.35, -2.95), Vector3(1.1, 0.95, -3.25), Vector3(-0.7, 0.95, -3.9)]
	const FIG := [Vector3(-0.7, 0, -3.8), Vector3(2.9, 0, -3.6), Vector3(-4.5, 0, -3.0), Vector3(4.3, 0, -2.8)]
	const KNOPF := ["[E] Moos vom Schild kratzen", "[E] Moos von der Baumscheibe kratzen", "[E] Moos von den Figuren kratzen"]
	var ab := 0                   # Bits: was schon frei ist
	var moos: Array = []
	var fig: Array = []

	func bauen() -> void:
		teil("LagerPlatz")
		kiste(Vector3(3.2, 2.2, 3.4), Vector3(0, 1.1, 0.7))
		kiste(Vector3(1.9, 2.0, 0.4), Vector3(-2.65, 1.0, -2.75))
		rohr(0.8, 1.9, Vector3(1.1, 0, -2.9))
		var e := damals()
		var l := schrift(main.welten.welt_name(), Vector3(-2.65, 1.42, -2.82), 60, main.welten.welt_name() != main.welten.NAME_OHNE)
		l.width = 390
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var zahl := tr("Runde %d") % int(e.nr)
		if int(e.b) > 0:
			zahl += "\n" + tr("%d Bäume") % int(e.b)
		if float(e.h) >= 1.0:
			zahl += "\n" + tr("%d Stunden") % int(e.h)
		schrift(zahl, Vector3(1.1, 0.98, -3.12), 58)
		fig = []
		for i in mini(e.l.size(), FIG.size()):
			var n := gelenk(FIG[i])
			teil("LagerFigur%d" % i, Vector3.ZERO, 0.0, n)
			schrift(str(e.l[i][0]).left(12), Vector3(0, 0.12, -0.47), 34, true, PI, n)
			fig.append(n)
		moos = []
		for i in MOOS.size():
			moos.append(teil("LagerMoos%d" % i, MOOS[i]))
		zeigen()

	func zeigen() -> void:
		if gefunden():
			ab = 7
		for i in moos.size():
			if is_instance_valid(moos[i]):
				moos[i].visible = ab & (1 << i) == 0

	func nah(delta: float) -> void:
		var cam: Camera3D = main.get_viewport().get_camera_3d()
		if ab & 4 == 0 or cam == null or ich().length() > 14.0:
			return
		for n: Node3D in fig:
			var zu: Vector3 = n.global_position + Vector3(0, 1, 0) - cam.global_position
			if zu.normalized().dot(-cam.global_transform.basis.z) < 0.35:  # du schaust weg: schnell umdrehen
				var l := ich() - n.position
				n.rotation.y = atan2(-l.x, -l.z)

	func bitte(s: int, was: String, i: int) -> void:
		if was != "tipp" or i < 0 or i > 2 or not darf(s, 9.0):
			return
		alle("ab", [i])
		if ab == 7:
			sp.fertig(z, s, 2.2)
			geschenk(s, "kohle", 3, "Unter dem Moos lagen noch 3 Kohle von euch. Fast wie neu.")

	func fx(_was: String, d: Array) -> void:
		var i := clampi(int(d[0]), 0, 2)
		var neu := ab & (1 << i) == 0
		ab |= 1 << i
		if not hoert():
			return
		if neu:
			ton("raschel", welt(MOOS[i]), 2.0)
			ton("ritsch", welt(MOOS[i]), -3.0, 0.8)
			for k in 3:
				funken(MOOS[i] + Vector3(k * 0.5 - 0.5, 0, -0.2), Color(0.42, 0.62, 0.25), 12)
		zeigen()
		var e := damals()
		var satz: String = ["Hier hat eure letzte Runde angefangen. Das Zelt war damals schon schief." , "Jeder Ring ist ein Tag. Der dicke Ring war der Tag mit den Bohnen.",
			"Die Affen haben euch geschnitzt! Dreht euch mal kurz um."][i]
		if i == 1 and int(e.b) > 0:
			satz = "%d Bäume in Runde %d. Jemand hat jeden einzelnen in das Holz geritzt." % [int(e.b), int(e.nr)]
		sagen(satz, Vector3(MOOS[i].x * 0.7, 2.9, -3.0), 5.0)

	func stand() -> Array:
		return [ab]

	func setze(d: Array) -> void:
		ab = int(d[0])
		zeigen()

	func target() -> Array:
		for i in 3:
			if schaut(welt(MOOS[i]), 3.2, 0.85):
				return [i]
		return []

	func prompt(t: Array) -> String:
		return KNOPF[t[0]] if ab & (1 << int(t[0])) == 0 else "[E] Anschauen"

	func use(t: Array) -> void:
		will("tipp", t[0])


# ================================================================ Das Affen-Museum

class Museum extends Grund:
	## Affen haben euren Kram aus der letzten Runde eingesammelt und stellen ihn aus. Der Museums-Affe erklärt jedes Stück. Alles falsch.
	const SOCKEL := [Vector3(-3.0, 0.95, -2.1), Vector3(-1.05, 0.95, -2.7), Vector3(1.05, 0.95, -2.7), Vector3(3.0, 0.95, -2.1)]
	const STUECK := [  # Modell in items.glb (T = werkzeug.glb), so nennt es der Affe, das erzählt er
		["stiefel", "Schiff", "Ein Schiff für sehr kleine Kapitäne. Es ist untergegangen. Zweimal."],
		["Tool1", "Rückenkratzer", "Ein Rückenkratzer! Vorsicht, er kratzt sehr gründlich."],
		["fisch", "Kamm", "Das ist ein Kamm. Danach riecht man gut, sagt meine Oma."],
		["karte", "Taschentuch", "Ein Taschentuch. Leider hat es jemand vollgekritzelt."],
		["kohle", "Ei", "Ein schwarzes Ei. Wir brüten es seit einem Jahr aus. Bald ist es so weit."],
		["ente", "Der Chef", "Das war der Chef der Holzfäller. Er sagt nichts. Er quietscht nur."],
		["melone", "Fußball", "Ein Fußball. Er hält genau einen Schuss."],
		["stuhl", "Hut", "Ein Hut mit vier Beinen. Damit er nicht wegläuft."],
		["messer", "Spiegel", "Ein ganz schmaler Spiegel. Wer hineinschaut, sieht einen schmalen Affen."],
		["fass", "Hose", "Eine Hose aus Holz. Sehr warm. Hinsetzen geht nicht."]]
	const START := "Willkommen im Affen-Museum! Alles hier ist uralt. Von letzter Woche."
	const ENDE := "Das war alles! Der Eintritt kostet zwei Bananen. Ach was, hier, nehmt welche."
	var gesehen := 0
	var affe := {}
	var ziel := 0.0
	var hopp := 0.0
	var arm := 0.0
	var ding: Array = []
	var begruesst := false

	## Vier der zehn Stücke, jede Runde andere
	func auswahl() -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([main.season, z])
		var l := range(STUECK.size())
		var aus := []
		for i in 4:
			aus.append(l.pop_at(rng.randi() % l.size()))
		return aus

	func bauen() -> void:
		teil("MuseumHaus")
		kiste(Vector3(5.2, 3.2, 0.3), Vector3(0, 1.6, 1.9))
		schrift("AFFEN-MUSEUM", Vector3(0, 4.2, -0.04), 66)
		ding = []
		var a := auswahl()
		for i in 4:
			rohr(0.42, 0.95, Vector3(SOCKEL[i].x, 0, SOCKEL[i].z))
			var st: Array = STUECK[a[i]]
			var axt: bool = str(st[0]).begins_with("Tool")
			var mi := modell("res://models/werkzeug.glb" if axt else "res://models/items.glb", st[0], SOCKEL[i])
			var box := mi.mesh.get_aabb()
			mi.scale = Vector3.ONE * (0.62 / maxf(0.1, box.size.y) if box.size.y > box.size.x else 0.72 / maxf(0.1, box.size.x))
			mi.position.y -= box.position.y * mi.scale.y
			ding.append(mi)
			schrift(st[1], SOCKEL[i] + Vector3(0, -0.45, -0.505), clampi(330 / tr(st[1]).length(), 22, 44))
		affe = FIGUREN.bauen(main, node, "affe", Vector3(0, 0, -0.9), 0.0, 0, "Hut_spaeher")
		affe.n.scale = Vector3.ONE * 1.35

	func nah(delta: float) -> void:
		arm = maxf(0.0, arm - delta)
		hopp = maxf(0.0, hopp - delta)
		var n: Node3D = affe.n
		var weg := ziel - n.position.x
		n.position.x = move_toward(n.position.x, ziel, delta * 2.6)
		n.position.y = absf(sin(uhr * 9.0)) * (0.12 if absf(weg) > 0.05 or hopp > 0.0 else 0.0)
		affe.arm_r.rotation.x = lerpf(affe.arm_r.rotation.x, 1.7 + sin(uhr * 6.0) * 0.15 if arm > 0.0 else 0.0, minf(1.0, delta * 8.0))
		var l := ich() - n.position
		if l.length() < 14.0:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-l.x, -l.z), minf(1.0, delta * 5.0))
		for i in ding.size():
			ding[i].rotation.y += delta * 0.4
		if not begruesst and ich().length() < 9.0:
			begruesst = true
			ton("quak", welt(n.position), -2.0, 1.5)
			_red(START, 5.0)

	func _red(t: String, sek: float) -> void:
		sagen(t, Vector3(ziel * 0.7, 2.65, -1.6), sek)
		arm = sek * 0.7

	func bitte(s: int, was: String, i: int) -> void:
		if was != "tipp" or i < 0 or i > 3 or not darf(s, 9.0):
			return
		alle("zeig", [i])
		if gesehen == 15:
			sp.fertig(z, s, 5.0)
			geschenk(s, "banane", 2, "Der Museums-Affe hat dir 2 Bananen geschenkt. Das war der Eintritt, nur andersrum.")

	func fx(_was: String, d: Array) -> void:
		var i := clampi(int(d[0]), 0, 3)
		gesehen |= 1 << i
		if not hoert():
			return
		ziel = SOCKEL[i].x * 0.8
		hopp = 0.8
		begruesst = true
		ton("kicher", welt(SOCKEL[i]), -2.0, 1.2)
		_red(STUECK[auswahl()[i]][2], 5.0)
		var tw: Tween = ding[i].create_tween()
		tw.tween_property(ding[i], "position:y", ding[i].position.y + 0.35, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ding[i], "position:y", SOCKEL[i].y - ding[i].mesh.get_aabb().position.y * ding[i].scale.y, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if gesehen == 15 and not gefunden():
			spaeter(5.2, func(): _red(ENDE, 5.0))

	func stand() -> Array:
		return [gesehen]

	func setze(d: Array) -> void:
		gesehen = int(d[0])

	func target() -> Array:
		for i in 4:
			if schaut(welt(SOCKEL[i] + Vector3(0, 0.1, 0)), 3.0, 0.86):
				return [i]
		return []

	func prompt(_t: Array) -> String:
		return "[E] Was ist das?"

	func use(t: Array) -> void:
		will("tipp", t[0])


# ================================================================ Der Baum, der euch kennt

class Kenner extends Grund:
	## Ein alter Baum mit Gesicht. Er hat euch die ganze letzte Runde zugeschaut und stellt drei Fragen. Falsch ist auch lustig: Eicheln auf den Kopf.
	const TAFEL := [Vector3(3.0, 1.3, -3.74), Vector3(0, 1.3, -4.24), Vector3(-3.0, 1.3, -3.74)]
	const FALSCH := ["Falsch! Nochmal! Und Eicheln auf den Kopf!", "Nein, nein, nein! Ich war doch dabei!", "Quatsch mit Soße! Noch ein Versuch."]
	const GUT := ["Stimmt! Ich habe alles gesehen. Bäume gucken immer.", "Richtig! Ihr seid klüger als Fritz."]
	const ENDE := "Alles richtig! Ihr seid es wirklich! Ich dachte schon, ihr kommt nie wieder."
	const PAUSE := 3.2
	var nr_frage := 0              # 0 bis 2, 3 = geschafft
	var mal := 0
	var warte := 0.0
	var mund: Node3D
	var brauen: Node3D
	var tafel: Array = []
	var boese := 0.0
	var gefragt := -1

	func bauen() -> void:
		teil("KennerBaum")
		rohr(1.5, 6.0, Vector3.ZERO)
		for q in [-1.0, 1.0]:
			form(SphereShape3D.new(), Vector3(q * 1.7, 0.1, -1.0))
		mund = teil("KennerMund", Vector3(0, 2.2, -1.75))
		brauen = teil("KennerBrauen", Vector3(0, 3.85, -1.8))
		tafel = []
		for t in TAFEL:
			kiste(Vector3(1.9, 1.6, 0.2), Vector3(t.x, 0.8, t.z + 0.08))
			var l := schrift("", t, 44, true)
			l.width = 400
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tafel.append(l)
		gefragt = -1

	## [Frage, [drei Antworten], welche stimmt]. Alle rechnen das gleich aus
	func frage() -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([main.season, z, mal, nr_frage])
		var e := damals()
		var liste := [["Wie heißt euer Camp?", tr(main.welten.welt_name()), ["Stumpfhausen", "Affenfels", "Hotel Matsch"]],
			["Wer hat den Mega-Baum gefällt?", str(e.w), e.l.map(func(w): return str(w[0])) + [tr("Opa Ewald"), tr("Gans Gerda")]]]
		if int(e.b) >= 10:
			liste.append(["Wie viele Bäume habt ihr letzte Runde gefällt?", "%d" % int(e.b), ["%d" % int(e.b * 0.4), "%d" % int(e.b * 3 + 7)]])
		if e.l.size() > 1 and int(e.l[0][1]) > int(e.l[1][1]):
			liste.append(["Wer hat letzte Runde die meisten Bäume gefällt?", str(e.l[0][0]), e.l.slice(1).map(func(w): return str(w[0])) + [tr("Fritz im Schlaf")]])
		if float(e.h) >= 2.0:
			liste.append(["Wie viele Stunden hat letzte Runde gedauert?", "%d" % int(e.h), ["%d" % (int(e.h) * 2 + 1), "%d" % (int(e.h) + 900)]])
		var spass := [["Und was bin ich?", "Ein Baum", ["Eine Gurke", "Ein Zahnarzt"]], ["Was mag ich gar nicht?", "Äxte", ["Regen", "Schöne Lieder"]], ["Was habe ich im Bart?", "Moos", ["Suppe", "Noch einen Bart"]]]
		var f: Array = spass[(mal + main.season) % spass.size()] if nr_frage == 2 else liste[(mal * 2 + nr_frage + main.season) % liste.size()]
		var andere := []
		for a in f[2]:
			if tr(a) != tr(f[1]) and not tr(a) in andere:
				andere.append(tr(a))
		while andere.size() > 2:
			andere.remove_at(rng.randi() % andere.size())
		if andere.size() < 2:
			andere.append(tr("Der Weihnachtsmann"))
		var ri := rng.randi() % 3
		andere.insert(ri, tr(f[1]))
		return [f[0], andere, ri]

	func lauf(delta: float) -> void:
		if warte > 0.0:
			warte -= delta
			if warte <= 0.0 and nr_frage > 2:
				nr_frage = 0
				mal += 1

	func nah(delta: float) -> void:
		boese = maxf(0.0, boese - delta)
		var redet: bool = _b_t > 0.4
		mund.scale.y = lerpf(mund.scale.y, 0.8 + 0.7 * absf(sin(uhr * 9.0)) if redet else 0.45, minf(1.0, delta * 14.0))
		brauen.position.y = lerpf(brauen.position.y, 3.68 if boese > 0.0 else 3.85 + 0.09 * sin(uhr * 1.3), minf(1.0, delta * 9.0))
		var soll: int = -1 if warte > 0.0 or ich().length() > 12.0 else mal * 4 + nr_frage
		if soll == gefragt:
			return
		gefragt = soll
		if soll < 0:
			return
		var f := frage()
		for i in 3:
			tafel[i].text = main.SPRACHE.verdecken(f[1][i])
			tafel[i].font_size = clampi(620 / maxi(1, str(f[1][i]).length()), 32, 88)
		ton("ausruf", welt(Vector3(0, 3, -2)), -4.0, 0.6)
		sagen(f[0], Vector3(0, 5.2, -3.0), 60.0)

	func bitte(s: int, was: String, i: int) -> void:
		if was != "tipp" or i < 0 or i > 2 or warte > 0.0 or nr_frage > 2 or not darf(s, 9.0):
			return
		if i != int(frage()[2]):
			alle("falsch", [i, nr_frage, mal])
			return
		alle("gut", [i, nr_frage + 1, mal])
		if nr_frage > 2:
			sp.fertig(z, s, 3.0)
			geschenk(s, "kokos", 1, "Der Baum hat dir eine Kokosnuss geschenkt. Er ist gar keine Palme. Frag nicht.")

	func fx(was: String, d: Array) -> void:
		var i := clampi(int(d[0]), 0, 2)
		nr_frage = clampi(int(d[1]), 0, 3)
		mal = int(d[2])
		warte = PAUSE if nr_frage < 3 else 9.0
		if not hoert():
			return
		if was == "falsch":
			boese = 3.0
			ton("grunz", welt(Vector3(0, 2.4, -2)), 1.0, 0.6)
			sagen(FALSCH[randi() % FALSCH.size()], Vector3(0, 5.2, -3.0), 3.0)
			for p in main.players_node.get_children():  # Eicheln für alle, die danebenstehen
				if hier(p.global_position).length() < 9.0:
					for k in 3:
						main.chips(p.global_position + Vector3(0, 2.2 + k * 0.3, 0), Color(0.55, 0.36, 0.16), 8)
					ton("klopf", p.global_position + Vector3(0, 1.8, 0), 0.0, 1.5)
			return
		ton("perfekt", welt(TAFEL[i]), -3.0)
		funken(TAFEL[i] + Vector3(0, 0.4, -0.2), Color(1.0, 0.85, 0.3), 18)
		sagen(ENDE if nr_frage > 2 else GUT[(nr_frage + mal) % GUT.size()], Vector3(0, 5.2, -3.0), 6.0 if nr_frage > 2 else 3.0)

	func stand() -> Array:
		return [nr_frage, mal]

	func setze(d: Array) -> void:
		if warte <= 0.0:
			nr_frage = int(d[0])
			mal = int(d[1])

	func target() -> Array:
		if warte > 0.0:
			return []
		for i in 3:
			if schaut(welt(TAFEL[i]), 3.2, 0.88):
				return [i]
		return []

	func prompt(_t: Array) -> String:
		return "[E] Das stimmt!"

	func use(t: Array) -> void:
		will("tipp", t[0])
