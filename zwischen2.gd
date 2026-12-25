extends "res://zwischen.gd"
## vv-spaet: die Szenen für Zone 11 (Runde 196), 13 bis 15 und 21 bis 24, mit fünf neuen Spielarten: zieh (schnell ziehen, sonst rutscht es zurück),
## raten (drei Schilder, eins stimmt), reihe (nach Größe antippen), huepf (springen, ohne Taste [E]) und bring (tragen, einer trägt).
## Ablauf, Netz, Belohnung und Prüfung kommen aus zwischen.gd.

const NEUE := {
	"liane": [11, "zieh", 9, "Lumi: Da vorn hängt ein Affe kopfüber in einer Liane. Ich glaube, das war so nicht geplant.", "[E] An der Liane ziehen (schnell drücken)", "Der Affe ist wieder unten. Er schaukelt morgen weiter.", "creak"],
	"rueck": [11, "zeit", 3, "Lumi: Oje, da liegt eine Schildkröte auf dem Rücken und schaukelt! Gib ihr Schwung, wenn sie ganz auf der Seite ist.", "[E] Der Schildkröte Schwung geben", "Die Schildkröte steht wieder auf allen vier Beinen.", "quiek"],
	"stapel": [11, "reihe", 4, "Lumi: Vier Schildkröten wollen aufeinander klettern. Die größte muss ganz nach unten!", "[E] Diese Schildkröte hochheben", "Der Schildkrötenturm steht. Die kleinste sieht jetzt alles.", "boing"],
	"loch": [13, "zieh", 8, "Lumi: Da vorn guckt ein Affe aus dem Boden. Aber falsch herum!", "[E] Am Affen ziehen (schnell drücken)", "Der Affe steht wieder richtig herum.", "schnatter"],
	"raetsel": [13, "raten", 1, "Lumi: Die Eule da vorn stellt jedem ein Rätsel. Trau dich!", "[E] Das ist die Lösung", "Das Rätsel der Eule ist gelöst.", "huhu"],
	"turm": [13, "reihe", 4, "Lumi: Vier Steine und ein Affe, der sie stapeln will. Der größte muss ganz nach unten!", "[E] Diesen Stein auflegen", "Der Steinturm steht. Jetzt darf niemand niesen.", "stein"],
	"laub": [14, "huepf", 6, "Lumi: Was für ein Blätterhaufen! Hüpf mitten hinein, immer wieder.", "", "Das Eichhörnchen hat seine Nuss wieder.", "raschel"],
	"ei": [14, "bring", 1, "Lumi: Da liegt ein Ei auf dem Boden. Das Nest ist bestimmt ganz in der Nähe.", "[E] Das Ei vorsichtig aufheben", "Das Ei liegt wieder warm im Nest.", "pop"],
	"hut": [14, "folgen", 1, "Lumi: Da hüpft ein Hut durch den Wald. Ganz ohne Kopf!", "[E] Den Hut festhalten", "Der Hut ist gefangen. Er wollte nur einmal die Welt sehen.", "wusch"],
	"chor": [15, "merken", 4, "Lumi: Vier Frösche, und jeder kann nur einen Ton. Hör zu und tipp sie genauso an!", "[E] Den Frosch antippen", "Die Frösche singen heute Abend im Chor.", "quak"],
	"stiefel": [15, "zieh", 8, "Lumi: Da steckt ein Stiefel im Matsch. Zieh, bevor er ganz verschwindet!", "[E] Am Stiefel ziehen (schnell drücken)", "Der Stiefel ist draußen. Darin hat ein Frosch gewohnt.", "blubber"],
	"zaehl": [15, "raten", 1, "Lumi: Im Tümpel da vorn planschen Frösche. Zähl mit, wie oft einer hochspringt!", "[E] Diese Zahl nehmen", "Richtig gezählt! Die Frösche verbeugen sich.", "plumps"],
	"hase": [21, "huepf", 6, "Lumi: Ein Hase übt hüpfen und traut sich nicht allein. Hüpf mit ihm!", "", "Der Hase hüpft jetzt höher als du.", "quiek"],
	"torte": [21, "bring", 1, "Lumi: Eine Torte, mitten im Wald! Trag sie zum Geburtstagskind. Aber bitte nicht hüpfen!", "[E] Die Torte tragen", "Die Torte ist heil angekommen.", "pling"],
	"lampen": [21, "finden", 4, "Lumi: Vier Laternen, und alle sind aus. Mach ihnen doch Licht!", "[E] Die Laterne anzünden", "Alle vier Laternen leuchten unter den Kirschblüten.", "feuerzeug"],
	"trommeln": [22, "reihe", 4, "Lumi: Vier Trommeln! Fang mit der kleinsten an und hör mit der größten auf.", "[E] Auf diese Trommel schlagen", "Das war ein Trommelwirbel. Der ganze Hain wackelt.", "bongo"],
	"fisch": [22, "zeit", 3, "Lumi: Aus dem Fass springt ein goldener Fisch. Fang ihn, wenn er ganz oben ist!", "[E] Nach dem Fisch greifen", "Dreimal gefangen. Der Fisch will gleich noch einmal.", "plumps"],
	"taler": [22, "raten", 1, "Lumi: Drei Taler, aber nur einer ist echt. Der echte funkelt ab und zu.", "[E] Diesen Taler nehmen", "Der echte Taler ist gefunden.", "coin"],
	"stern": [23, "bring", 1, "Lumi: Da liegt ein Stern im Gras! Trag ihn zu dem Baum mit den Laternen, der ist hoch genug.", "[E] Den Stern auf den Arm nehmen", "Der Stern leuchtet wieder ganz oben.", "funkeln"],
	"mond": [23, "zieh", 10, "Lumi: Der kleine Mond ist heruntergerutscht. Zieh am Seil, dann steigt er wieder!", "[E] Am Seil ziehen (schnell drücken)", "Der kleine Mond hängt wieder richtig.", "creak"],
	"schlaf": [23, "folgen", 1, "Lumi: Da läuft ein Affe mit geschlossenen Augen durch den Wald! Geh ihm lieber nach.", "[E] Den Affen zudecken", "Der Affe schläft jetzt dort, wo er hingehört.", "sz_schnarch"],
	"prisma": [24, "reihe", 4, "Lumi: Vier Kristalle! Schlag sie an, vom größten bis zum kleinsten.", "[E] Den Kristall anschlagen", "Die Kristalle klingen von selbst weiter.", "z_kling"],
	"spross": [24, "huepf", 6, "Lumi: Da vorn klingt der Boden. Hüpf ein paarmal darauf, vielleicht wächst dort etwas!", "", "Aus dem Boden ist ein Kristallbusch gewachsen.", "z_kling"],
	"wicht": [24, "still", 10, "Lumi: Hinter den Kristallen wohnt ein Wicht. Geh näher heran und bleib dann ganz still stehen.", "", "Der Wicht hat sich herausgetraut.", "kicher"]}

## Frage, richtige Antwort, zwei falsche
const RAETSEL := [["Ich werde größer, wenn man etwas wegnimmt. Was bin ich?", "Ein Loch", "Ein Kuchen", "Ein Affe"],
	["Ich habe viele Blätter und bin doch kein Baum. Was bin ich?", "Ein Buch", "Ein Stein", "Ein Fisch"],
	["Ich falle jeden Abend und tue mir nie weh. Wer bin ich?", "Die Nacht", "Die Axt", "Die Kokosnuss"]]
const GROSS := [0.55, 0.75, 1.0, 1.3]     # reihe: vier Größen
const STEIN := 8.0                        # turm: Größe der Steine
const HOCH := 0.45                        # huepf: so hoch über dem Boden ist man gesprungen
const TRAGT_BIS := 60.0                   # bring: so weit weg vom Anfang, dann liegt es wieder dort

var in_luft := {}             # Host: Spieler -> gerade gesprungen
var zug_ms := 0               # Host: letzter Zug am Seil
var weich := 0.0              # zieh, huepf: der Stand, weich nachgezogen


func _init() -> void:
	SZ = SZ.merged(NEUE)


# ---------------------------------------------------------------- Host

## raten [welche stimmt, welches Rätsel oder Zahl], reihe [Größe auf Platz 0 bis 3], bring [wer trägt]
func _wuerfeln(a: String) -> Array:
	match a:
		"raten":
			return [randi() % 3, randi() % 3]
		"reihe":
			var l := range(4)
			while l == range(4) or l == [3, 2, 1, 0]:
				l.shuffle()
			return l
		"bring":
			return [0]
	return super(a)


func _host_szene() -> void:
	super()
	if akt.is_empty() or int(akt.e) == 1:
		return
	if art() == "zieh" and int(akt.n) > 0 and Time.get_ticks_msec() - zug_ms > 900:
		akt.n = int(akt.n) - 1
		_senden()
	elif art() == "bring" and int(akt.x[0]) != 0:
		var p: Node3D = main._player(int(akt.x[0]))
		var weit: float = main._flat(p.global_position).distance_to(akt.o[1]) if p else INF
		if weit < 3.2:
			_fertig(main._pname(int(akt.x[0])))
		elif weit > TRAGT_BIS:
			_fallen()


func _fallen() -> void:
	akt.x[0] = 0
	alle("tat", [0, false])
	_senden()


## Host, jedes Bild: wer ist gerade gesprungen?
func _spruenge() -> void:
	for p in main.players_node.get_children():
		var ort: Vector3 = p.global_position if p == main.local_player else p.target_pos
		var hoch: bool = ort.y > HOCH and not p.riding
		if hoch and not in_luft.get(p.peer_id, false):
			if art() == "bring" and akt.id == "torte" and int(akt.x[0]) == p.peer_id:
				_fallen()
			elif art() == "huepf" and main._flat(ort).distance_to(akt.o[0]) < 4.0:
				akt.n = int(akt.n) + 1
				alle("tat", [0, true])
				_senden()
				if int(akt.n) >= int(SZ[akt.id][2]):
					_fertig(main._pname(p.peer_id))
					return
		in_luft[p.peer_id] = hoch


func _zug(s: int, i: int, wann: float) -> void:
	var gut := true
	var fertig := false
	match art():
		"zieh":
			akt.n = int(akt.n) + 1
			zug_ms = Time.get_ticks_msec()
			fertig = int(akt.n) >= int(SZ[akt.id][2])
		"raten":
			if i > 2:
				return
			gut = i == int(akt.x[0])
			fertig = gut
			if not gut and akt.id != "raetsel":
				akt.x = _wuerfeln("raten")
				zu_ms = Time.get_ticks_msec() + 2500
		"reihe":
			if i > 3:
				return
			if _rang(i) < int(akt.n):
				return  # liegt schon
			gut = _rang(i) == int(akt.n)
			akt.n = int(akt.n) + 1 if gut else 0
			fertig = int(akt.n) == 4
		"bring":
			if int(akt.x[0]) != 0 or i != 0:
				return
			akt.x[0] = s
		"huepf":
			return
		_:
			super(s, i, wann)
			return
	alle("tat", [i, gut])
	_senden()
	if fertig:
		_fertig(main._pname(s))


## Als wievielter ist der Stein, die Trommel, der Kristall auf Platz i dran?
func _rang(i: int) -> int:
	return int(akt.x[i]) if akt.id == "trommeln" else 3 - int(akt.x[i])


# ---------------------------------------------------------------- Alle

func _platz(i: int) -> Vector3:
	match akt.id:
		"prisma":
			return [Vector3(2.7, 0, 0.0), Vector3(1.0, 0, 0.9), Vector3(-1.0, 0, 0.9), Vector3(-2.7, 0, 0.0)][i]
		"turm", "trommeln", "stapel":
			return [Vector3(2.0, 0, -0.2), Vector3(0.75, 0, -0.7), Vector3(-0.75, 0, -0.7), Vector3(-2.0, 0, -0.2)][i]
		"chor":
			return [Vector3(1.9, 0, 0.2), Vector3(0.75, 0, 1.4), Vector3(-0.75, 0, 1.4), Vector3(-1.9, 0, 0.2)][i]
		"raetsel", "zaehl", "taler":
			return Vector3(1.7 - 1.7 * i, 0, -0.9 if akt.id != "taler" else 0.0)
		"lampen":
			return [Vector3(2.0, 0, 0), Vector3(0.7, 0, 1.6), Vector3(-1.2, 0, 1.3), Vector3(-1.8, 0, -0.8)][i]
	return super(i)


func _fig(ort: Vector3, hut := "") -> Dictionary:
	return FIG.bauen(main, node, "affe", ort, 0.0, 0, hut)


## Frosch in einer Hülle, damit seine Worte nicht mitwachsen
func _frosch(ort: Vector3, gr: float) -> Node3D:
	var h := Node3D.new()
	h.position = ort
	node.add_child(h)
	m("tiere", "Frosch", Vector3.ZERO, gr, 0.0, h)
	return h


## Schildkröte aus campleben159, mit Kopf und vier Beinen
func _kroete(ort: Vector3, gr: float) -> Node3D:
	var h := Node3D.new()
	h.position = ort
	h.scale = Vector3.ONE * gr
	node.add_child(h)
	m("campleben159", "Kroete", Vector3.ZERO, 1.0, 0.0, h)
	var kuppel := MeshInstance3D.new()  # im Camp wächst dort ein Garten, hier schließt eine Kuppel den Panzer
	var kugel := SphereMesh.new()
	kugel.radius = 0.7
	kugel.height = 0.5
	kugel.radial_segments = 10
	kugel.rings = 6
	kuppel.mesh = kugel
	kuppel.material_override = main.funktionen.mat(Color(0.36, 0.5, 0.2))
	kuppel.position.y = 0.94
	h.add_child(kuppel)
	m("campleben159", "KroeteKopf", Vector3(0, 0.42, -0.82), 1.0, 0.0, h).name = "Kopf"
	for i in 4:
		m("campleben159", "KroeteBein", Vector3(-0.62 if i % 2 else 0.62, 0.38, -0.55 if i < 2 else 0.58), 1.0, 0.0, h).name = "Bein%d" % i
	return h


## Schild mit einer Antwort
func _antwort(i: int, text: String) -> void:
	var s := m("ziele", "WahlSchild", _platz(i), 0.9, PI)
	tl["s%d" % i] = s
	main.funktionen.kiste(s, Vector3(1.0, 0.42, 0.04), Vector3(0, 1.0, 0.09), Color(0.96, 0.9, 0.74))
	var l: Label3D = main.funktionen.schild(s, text, Vector3(0, 1.0, 0.12), 42, Color(0.2, 0.13, 0.08), 0.0)
	l.name = "Text"
	l.width = 215.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _bauen() -> void:
	weich = 0.0
	super()
	match akt.id:
		"liane":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			tl.affe = FIG.bauen(main, tl.wer, "affe")
			tl.affe.n.rotation.z = PI
			tl.seil = m("grossmomente", "Seil", Vector3(0, 9.0, 0), 1.3)
			tl.zug = m("grossmomente", "Seil", Vector3(1.1, 9.0, -0.3), 1.3)
			for s in [tl.seil, tl.zug]:
				_farbe(s, Color(0.2, 0.5, 0.15), 0.6)
			tl.griff = m("grossmomente", "SeilGriff", Vector3(1.1, 1.3, -0.3), 1.0)
			fig = {"n": tl.wer}
		"rueck":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			tl.k = _kroete(Vector3.ZERO, 1.25)
			fig = {"n": tl.wer}
		"stapel":
			for i in 4:
				tl["k%d" % i] = _kroete(_platz(i), GROSS[int(akt.x[i])] * 0.8)
			fig = {"n": tl["k%d" % range(4).filter(func(j): return _rang(j) == 3)[0]]}
		"loch":
			m("einfall168", "GrabLoch", Vector3.ZERO, 1.3)
			fig = _fig(Vector3(0, 1.0, 0))
			fig.n.rotation.z = PI
		"raetsel":
			m("winter", "Stumpf", Vector3(0, 0, 1.5), 2.5)
			tl.wer = m("tiere", "Eule", Vector3(0, 1.1, 1.5), 1.7)
			fig = {"n": tl.wer}
			for i in 3:
				_antwort(i, tr(RAETSEL[int(akt.x[1])][1 + posmod(i - int(akt.x[0]), 3)]))
		"turm":
			fig = _fig(Vector3(1.5, 0, 1.7))
			for i in 4:
				tl["k%d" % i] = m("einfall168", "FlachStein", _platz(i), STEIN * GROSS[int(akt.x[i])], i * 1.3)
		"laub":
			tl.haufen = m("welt3", "Laub2", Vector3.ZERO, 1.25)
			tl.wer = m("fuehlen", "Eichhoernchen", Vector3.ZERO, 1.5)
			tl.wer.visible = false
			fig = {"n": tl.wer}
		"ei":
			tl.ding = m("tierhof", "Ei1", Vector3.ZERO, 0.9)
			m("winter", "Stumpf", lokal(1), 2.5)
			m("runden", "ChorNest", lokal(1) + Vector3(0, 1.05, 0), 1.0)
			tl.wer = m("band2", "BTukan", lokal(1) + Vector3(0.75, 1.05, 0), 1.0)
			fig = {"n": tl.wer}
		"hut", "schlaf":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			if akt.id == "hut":
				m("berufe", "Hut_pflanzer", Vector3.ZERO, 1.2, 0.0, tl.wer)
				fig = {"n": tl.wer}
			else:
				fig = FIG.bauen(main, tl.wer, "affe")
				m("einfall168", "MondMuetze", Vector3(0, 0.34, 0), 0.45, 0.0, fig.kopf)
		"chor":
			for i in 4:
				m("ecken", "Seerose", _platz(i), 0.55, i * 1.4)
				tl["k%d" % i] = m("tiere", "Frosch", _platz(i) + Vector3(0, 0.1, 0), 2.4 + 0.5 * i)
				_farbe(tl["k%d" % i], BUNT[i], 0.3)
		"stiefel":
			_farbe(m("natur", "Erdhaufen", Vector3(0, -0.05, 0), 2.6), Color(0.25, 0.16, 0.1), 0.6)
			tl.ding = m("items", "stiefel", Vector3(0, -0.6, 0), 1.6)
			tl.wer = _frosch(Vector3(0, 1.4, 0), 2.6)
			tl.wer.visible = false
			fig = {"n": tl.wer}
		"zaehl":
			m("zonen", "Tuempel", Vector3(0, 0.03, 2.0), 0.3)
			tl.wer = _frosch(Vector3(0, -1.0, 2.0), 3.0)
			fig = {"n": tl.wer}
			for i in 3:
				_antwort(i, str(3 + i))
		"hase":
			tl.wer = m("runden", "Hase", Vector3.ZERO, 1.0)
			fig = {"n": tl.wer}
		"torte":
			tl.stumpf = m("winter", "Stumpf", Vector3.ZERO, 1.6)
			tl.ding = m("einfall168", "Torte", Vector3(0, 0.72, 0), 1.3)
			tl.gast = FIG.bauen(main, node, "affe", lokal(1), node.to_local(akt.o[1]).angle_to(Vector3.FORWARD))
			tl.gast.n.look_at_from_position(akt.o[1], akt.o[0])
			m("look", "Hut9", Vector3(0, 0.34, 0), 1.1, 0.0, tl.gast.kopf)
			fig = {"n": tl.gast.n}
		"lampen":
			for i in 4:
				tl["k%d" % i] = m("natur", "Laternchen", _platz(i), 1.5, i * 0.7)
				_farbe(tl["k%d" % i], Color(0.13, 0.1, 0.12), 0.86)
				tl["l%d" % i] = licht(node, _platz(i) + Vector3(0, 1.4, 0), Color(1.0, 0.7, 0.35), 6.0, 0.0)
		"trommeln":
			for i in 4:
				tl["k%d" % i] = m("spass", "Trommel", _platz(i), 1.35 * GROSS[int(akt.x[i])], i * 0.9)
				_farbe(tl["k%d" % i], Color(1.0, 0.8, 0.2), 0.2)
		"fisch":
			m("grossmomente", "FFass", Vector3.ZERO, 1.15)
			tl.wer = m("items", "goldfisch", Vector3(0, 0.4, 0), 0.8)
			fig = {"n": tl.wer}
		"taler":
			for i in 3:
				tl["k%d" % i] = m("koennen", "HerzMuenze", _platz(i) + Vector3(0, 1.0, 0), 0.8)
				m("winter", "Stumpf", _platz(i), 1.3)
		"stern":
			tl.ding = m("grossmomente", "Stern", Vector3(0, 0.4, 0), 1.3)
			licht(tl.ding, Vector3(0, 0.2, 0), Color(1.0, 0.92, 0.55), 8.0, 1.8)
			m("ziele", "LaternenBaum", lokal(1), 1.0)
			licht(node, lokal(1) + Vector3(0, 2.4, 0), Color(1.0, 0.75, 0.4), 9.0, 1.0)
			fig = {"n": tl.ding}
		"mond":
			tl.wer = m("einfall168", "Mond", Vector3(0, 1.2, 0), 0.9)
			for t in [["MondAuge", Vector3(0.33, 0.16, -0.9)], ["MondAuge", Vector3(-0.33, 0.16, -0.9)], ["MondMund", Vector3(0, -0.34, -0.94)]]:  # Gesicht wie in mond.gd
				m("einfall168", t[0], t[1], 1.0, 0.0, tl.wer)
			tl.seil = m("grossmomente", "Seil", Vector3(0, 9.0, 0), 1.0)
			tl.griff = m("grossmomente", "SeilGriff", Vector3(1.5, 1.0, -0.4), 1.0)
			tl.zug = m("grossmomente", "Seil", Vector3(1.5, 9.0, -0.4), 1.0)
			licht(tl.wer, Vector3(0, -1.6, -0.6), Color(1.0, 0.95, 0.7), 8.0, 0.8)
			fig = {"n": tl.wer}
		"prisma":
			for i in 4:
				tl["k%d" % i] = m("zonen", "KristallGruppe", _platz(i) + Vector3(0, -0.12, 0), 0.5 * GROSS[int(akt.x[i])], i * 1.7)
				_farbe(tl["k%d" % i], BUNT[i], 0.35)
		"spross":
			tl.platte = m("einfall168", "FlachStein", Vector3(0, 0.05, 0), 8.0)
			_farbe(tl.platte, Color(0.6, 0.95, 1.0), 0.45)
			tl.busch = m("letzte", "KristallBusch", Vector3.ZERO, 0.05)
			licht(node, Vector3(0, 0.8, 0), Color(0.6, 0.9, 1.0), 6.0, 1.2)
		"wicht":
			for i in 3:
				m("zonen", "KristallGruppe", [Vector3(0.9, -0.1, 0.5), Vector3(-0.8, -0.1, 0.3), Vector3(0.1, -0.1, 1.5)][i], [0.5, 0.42, 0.6][i], i * 2.0)
			tl.wer = m("verborgen", "Wicht", Vector3(0, 0, 1.3), 1.1)
			fig = {"n": tl.wer}
	if art() == "folgen" and tl.has("wer"):
		tl.wo = akt.o[int(akt.n)]


## Wo ist das, was getragen wird, gerade?
func _getragen() -> Node3D:
	return main._player(int(akt.x[0])) if art() == "bring" and int(akt.x[0]) != 0 else null


func _tat(i: int, gut: bool) -> void:
	var o := punkt()
	match akt.id:
		"liane":
			ton("creak", o, 0.0, 0.8 + 0.06 * int(akt.n))
			main.chips(o + Vector3(1.1, 1.3, 0), Color(0.3, 0.6, 0.2), 8)
			if int(akt.n) == 4:
				sagt("Langsam! Meine Bananen fallen aus der Tasche!", 2.6, 1.9)
		"rueck":
			ton("boing" if gut else "plumps", o, 0.0, 0.8 + 0.1 * int(akt.n))
			main.chips(o + Vector3(0, 0.3, 0), Color(0.45, 0.6, 0.25), 12)
			sagt(["Hui! Gleich habe ich es!", "Noch ein kleines Stück!", "Ich sehe schon das Gras!"][int(akt.n) % 3] if gut else "Halt! Erst wenn ich ganz auf der Seite bin.", 2.4, 1.9)
		"stapel":
			tl["k%d" % i].set_meta("an", 1.0)
			ton("quiek" if gut else "boing", node.to_global(_platz(i)), 0.0, [1.6, 1.3, 1.0, 0.8][int(akt.x[i])])
			if not gut:
				main.float_text(o + Vector3(0, 2.3, 0), "Uff, zu schwer! Die größte muss nach unten.", Color(1.0, 0.8, 0.5), 44)
		"loch", "stiefel", "mond":
			ton({"loch": "schnatter", "stiefel": "blubber", "mond": "creak"}[akt.id], o, 0.0, 0.8 + 0.06 * int(akt.n))
			main.chips(o + Vector3(0, 0.3, 0), Color(0.45, 0.32, 0.2) if akt.id != "mond" else Color(1.0, 0.95, 0.7), 8)
			if int(akt.n) == 4:
				sagt({"loch": "Fester! Ich sehe nur Regenwürmer!", "stiefel": "Quak? Wer zieht da an meinem Haus?", "mond": "Hui, das kitzelt!"}[akt.id], 2.6, _kopf())
		"raetsel":
			if not gut:
				ton("huhu", o, 0.0, 0.7)
				sagt(["Nein. Denk noch einmal nach!", "Falsch! Das war aber mutig."][randi() % 2], 2.6, 1.3)
		"zaehl":
			if not gut:
				ton("quak", o, 0.0, 0.7)
				main.float_text(o + Vector3(0, 2.3, 0), "Verzählt! Schau noch einmal zu.", Color(1.0, 0.85, 0.5), 44)
		"taler":
			if not gut:
				ton("knack", o, 0.0, 1.2)
				main.chips(node.to_global(_platz(i) + Vector3(0, 1.0, 0)), Color(0.42, 0.24, 0.12), 24)
				main.float_text(o + Vector3(0, 1.9, 0), "Schokolade! Die Taler tauschen die Plätze.", Color(1.0, 0.85, 0.5), 44)
		"turm", "trommeln", "prisma":
			var k: MeshInstance3D = tl["k%d" % i]
			k.set_meta("an", 1.0)
			ton({"turm": "stein", "trommeln": "bongo", "prisma": "marimba"}[akt.id], node.to_global(_platz(i)), 1.0, [1.5, 1.2, 1.0, 0.8][int(akt.x[i])])
			main.chips(k.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.5) if gut else Color(0.6, 0.5, 0.45), 10)
			if not gut:
				ton("rumpel" if akt.id == "turm" else "boing", o, -4.0, 1.2)
				var satz := "Falscher Stein! Der größte zuerst." if akt.id == "turm" else ("Die kleinste zuerst, dann immer größer!" if akt.id == "trommeln" else "Der größte zuerst, dann immer kleiner!")
				main.float_text(o + Vector3(0, 2.3, 0), satz, Color(1.0, 0.8, 0.5), 44)
		"laub", "spross", "hase":
			ton({"laub": "raschel", "spross": "marimba", "hase": "boing"}[akt.id], o, 0.0, 0.8 + 0.08 * int(akt.n))
			for k in 4 if akt.id == "laub" else 1:
				main.chips(o + Vector3(randf_range(-1, 1), 0.8, randf_range(-1, 1)), {"laub": Color(0.95, 0.5, 0.15), "spross": Color(0.6, 0.95, 1.0), "hase": Color(1.0, 0.7, 0.8)}[akt.id], 14)
			if akt.id == "hase":
				tl.wer.set_meta("los", 1.0)
				if int(akt.n) == 3:
					sagt("Schau mal, ich bin fast in der Luft!", 2.6, 2.2)
		"ei", "stern", "torte":
			ton("pop" if gut else "plumps", o, 0.0, 1.0)
			if not gut and akt.id == "torte":
				main.float_text(o + Vector3(0, 1.9, 0), "Platsch! Zum Glück steht hier noch eine.", Color(1.0, 0.85, 0.5), 44)
		"fisch":
			ton("plumps", o, 0.0, 1.2)
			main.chips(o + Vector3(0, 1.1, 0), Color(0.5, 0.8, 1.0), 16)
			main.float_text(o + Vector3(0, 2.4, 0), ["Gefangen!", "Hab ihn! Und schon ist er wieder weg."][int(akt.n) % 2] if gut else "Daneben! Warte, bis er ganz oben ist.", Color(1.0, 0.9, 0.5) if gut else Color(1.0, 0.75, 0.5), 44)
		"lampen":
			ton("feuerzeug", node.to_global(_platz(i)), 0.0, 1.0)
			main.chips(node.to_global(_platz(i)) + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.4), 12)
		"chor":
			if i == 4:
				_vorspielen()
				return
			_kling(i)
			if not gut:
				main.float_text(o + Vector3(0, 2.2, 0), "Falscher Ton! Hör noch einmal zu.", Color(1.0, 0.8, 0.5), 44)
				get_tree().create_timer(1.3).timeout.connect(func():
					if node and not akt.is_empty() and akt.id == "chor":
						_vorspielen())
		_:
			super(i, gut)


## so hoch über dem Boden spricht die Figur
func _kopf() -> float:
	return {"loch": 1.7, "stiefel": 1.8, "mond": 1.4}.get(akt.id, 1.7)


func _ende() -> void:
	super()
	var o := punkt()
	match akt.id:
		"liane":
			tl.wer.position = Vector3(0, 0, 0.4)
			tl.affe.n.rotation.z = 0.0
			tl.affe.n.position.y = 0.0
			main.chips(o + Vector3(0, 0.6, 0), Color(0.3, 0.6, 0.2), 24)
			sagt("Danke! Jetzt ist oben wieder oben.", 5.0)
		"rueck":
			sagt("Endlich! Ich zähle seit gestern Wolken.", 5.0, 1.9)
		"stapel":
			main.confetti_at(o + Vector3(0, 3.0, 0))
			sagt("Ich bin die Größte! Von hier sehe ich bis zum Camp.", 5.0, 1.3)
		"loch":
			fig.n.rotation.z = 0.0
			fig.n.position = Vector3(0, 0, 0.9)
			sagt("Oh! Der Himmel ist ja oben. Danke!", 5.0)
		"raetsel":
			sagt("Huhu! Richtig. Du bist fast so klug wie ich.", 5.0, 1.3)
		"turm":
			sagt("Mein schönster Turm! Bitte nicht atmen.", 5.0)
		"laub":
			tl.wer.visible = true
			sagt("Meine Nuss! Die suche ich seit dem Sommer.", 5.0, 1.3)
		"ei":
			ton("kueken", akt.o[1], 0.0, 1.0)
			sagt("Danke! Ich war nur ganz kurz einkaufen.", 5.0, 1.3)
		"hut":
			sagt("Na gut. Dann eben wieder auf einen Kopf.", 5.0, 0.9)
		"chor", "lampen", "prisma", "trommeln":
			main.confetti_at(o + Vector3(0, 1.5, 0))
		"stiefel":
			tl.wer.visible = true
			sagt("He! Ich wollte gerade baden!", 5.0, 0.9)
		"zaehl":
			sagt("Quak! Du kannst ja richtig zählen.", 5.0, 1.2)
		"hase":
			sagt("Ich kann fliegen! Na ja, fast.", 5.0, 2.2)
		"torte":
			main.confetti_at(akt.o[1] + Vector3(0, 1.8, 0))
			sagt("Für mich? Mein Geburtstag ist doch erst morgen!", 5.0)
		"fisch":
			main.chips(o + Vector3(0, 1.4, 0), Color(1.0, 0.85, 0.3), 30)
		"taler":
			ton("coin", o, 2.0, 1.0)
			main.chips(o + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.3), 40)
		"stern":
			ton("funkeln", akt.o[1], 2.0, 1.2)
		"mond":
			sagt("So gehört sich das. Gute Nacht!", 5.0, 1.4)
		"schlaf":
			sagt("Zzz ... nur noch fünf Bananen ...", 5.0, 0.9)
		"spross":
			ton("funkeln", o, 2.0, 1.0)
		"wicht":
			ton("herz", o)
			sagt("Endlich jemand, der nicht zappelt!", 5.0, 1.3)


func bild(delta: float) -> void:
	super(delta)
	if multiplayer.is_server() and not akt.is_empty() and int(akt.e) == 0 and (art() == "huepf" or akt.id == "torte"):
		_spruenge()


func _ruf(o: Vector3) -> void:
	match akt.id:
		"liane":
			sagt(["Hallo? Kann mich jemand abpflücken?", "Der Himmel ist heute unten."][randi() % 2], 2.6, 1.9)
		"rueck":
			sagt(["Hin und her und hin und her ...", "Meine Beine laufen, aber ich komme nicht weg."][randi() % 2], 2.6, 1.9)
		"stapel":
			sagt(["Ich will nach ganz oben!", "Wer ist die größte von uns?"][randi() % 2], 2.4, 1.3)
		"loch":
			sagt(["Hmpf! Hilfe!", "Warum ist es hier so dunkel?"][randi() % 2], 2.2, _kopf())
		"raetsel":
			ruf_t = 6.5
			sagt(RAETSEL[int(akt.x[1])][0], 6.0, 1.3)
			if randi() % 2:
				return
		"stern":
			sagt(["Hier unten ist es so eng.", "Kommt mich jemand abholen?"][randi() % 2] if _getragen() == null else "Hui! So hoch war ich lange nicht.", 2.4, 1.0)
		"ei":
			sagt(["Wo ist mein Ei?", "Eins fehlt! Ich habe genau gezählt."][randi() % 2], 2.6, 1.3)
			o = akt.o[1]
		"torte":
			sagt(["Kommt denn niemand zu meiner Feier?", "Ich rieche Torte!"][randi() % 2], 2.6)
			o = akt.o[1]
		"hut":
			sagt(["Hui!", "Frei! Endlich frei!"][randi() % 2], 1.6, 0.9)
		"schlaf":
			sagt(["Zzz ... links herum ...", "Zzz ..."][randi() % 2], 2.0, 1.8)
		"hase":
			sagt(["Eins, zwei ... nein, doch nicht.", "Machst du es mir vor?"][randi() % 2], 2.4, 2.2)
		"mond":
			sagt(["Ups. Ausgerutscht.", "Von hier unten seht ihr alle so groß aus."][randi() % 2], 2.4, 1.4)
	super(o)


func _bewegen(delta: float) -> void:
	super(delta)
	var ziel_n := float(SZ[akt.id][2])
	weich = lerpf(weich, float(akt.n) / ziel_n if ende_t < 0.0 else 1.0, minf(1.0, delta * 7.0))
	match akt.id:
		"liane":
			tl.affe.arm_l.rotation.x = 2.8 + 0.35 * sin(uhr * 7.0)
			tl.affe.arm_r.rotation.x = 2.8 - 0.35 * sin(uhr * 7.0)
			if ende_t < 0.0:
				var fuss := 3.4 - 1.5 * weich   # so hoch hängen die Füße
				var pendel := 0.16 * sin(uhr * 1.7)
				tl.wer.position = Vector3(sin(pendel) * (9.0 - fuss), fuss - 1.5, 0)
				tl.affe.n.position.y = 1.5
				tl.affe.n.rotation.z = PI + pendel
				tl.seil.scale.y = 9.0 - fuss + 0.15
				tl.seil.rotation.z = pendel
				tl.zug.scale.y = 9.0 - tl.griff.position.y
			tl.griff.position.y = 1.5 - 0.6 * weich
			tl.seil.visible = ende_t < 0.0
		"rueck":
			var kipp := 0.5 + 0.55 * weich
			var w := PI + kipp * sin((fposmod(uhr, TAKT) - 1.65) / 1.6 * PI)
			if ende_t >= 0.0:
				w = lerpf(PI + kipp, TAU, minf(1.0, ende_t * 2.5))
			tl.k.rotation.z = w
			# der Panzer rollt auf dem Boden ab: Mitte bei 0,68, halbe Höhe 0,38, halbe Breite 0,9
			var halb := 1.25 * lerpf(0.4, 0.8, absf(sin(w)))
			tl.k.position = Vector3(0, lerpf(halb, 0.85, minf(1.0, ende_t * 2.5) if ende_t >= 0.0 else 0.0), 0) - Vector3(-sin(w), cos(w), 0) * 0.85
			for i in 4:
				tl.k.get_node("Bein%d" % i).rotation.x = 0.5 * sin(uhr * 8.0 + i * 1.7)
			tl.k.get_node("Kopf").rotation.y = 0.3 * sin(uhr * 2.0)
		"stapel":
			var hoch := 0.0
			for r in 4:
				var i := range(4).filter(func(j): return _rang(j) == r)[0] as int
				var kr: Node3D = tl["k%d" % i]
				var gr: float = GROSS[int(akt.x[i])] * 0.8
				var an := maxf(0.0, float(kr.get_meta("an", 0.0)) - delta * 2.0)
				kr.set_meta("an", an)
				var liegt := r < int(akt.n) or ende_t >= 0.0
				kr.position = kr.position.lerp(Vector3(0.04 * r * sin(uhr * 1.3 + r), hoch, 0.9) if liegt else _platz(i), minf(1.0, delta * 6.0))
				kr.scale = Vector3(gr, gr * (1.0 - 0.15 * sin(an * PI)), gr)
				kr.get_node("Kopf").rotation.y = 0.45 * sin(uhr * 1.6 + i * 1.9)
				hoch += gr * 1.02
		"loch":
			if ende_t < 0.0:
				fig.n.position.y = 1.0 + 0.75 * weich
				fig.n.rotation.z = PI + 0.12 * sin(uhr * 7.0)
			else:
				fig.arm_l.rotation.x = 2.8 + 0.3 * sin(uhr * 9.0)
				fig.arm_r.rotation.x = 2.8 - 0.3 * sin(uhr * 9.0)
		"turm":
			var hoch := 0.0
			for r in 4:  # der größte liegt unten
				var i := range(4).filter(func(j): return _rang(j) == r)[0] as int
				var st: MeshInstance3D = tl["k%d" % i]
				var liegt := r < int(akt.n) or ende_t >= 0.0
				var dick: float = STEIN * GROSS[int(akt.x[i])] * 0.07
				st.position = st.position.lerp(Vector3(0, hoch + dick * 0.5, 0.9) if liegt else _platz(i), minf(1.0, delta * 6.0))
				hoch += dick
			fig.arm_l.rotation.x = 2.6 + 0.3 * sin(uhr * 8.0) if ende_t >= 0.0 else 0.5
			fig.arm_r.rotation.x = 2.6 - 0.3 * sin(uhr * 8.0) if ende_t >= 0.0 else 0.5
		"trommeln", "prisma":
			for i in 4:
				var k: MeshInstance3D = tl["k%d" % i]
				var an := maxf(0.0, float(k.get_meta("an", 0.0)) - delta * 3.0)
				if ende_t >= 0.0:
					an = maxf(an, 0.5 + 0.5 * sin(ende_t * 14.0 - _rang(i) * 1.5))
				k.set_meta("an", an)
				var gr: float = (1.35 if akt.id == "trommeln" else 0.5) * GROSS[int(akt.x[i])]
				k.scale = Vector3(gr, gr * (1.0 - 0.18 * an if akt.id == "trommeln" else 1.0 + 0.12 * an), gr)
				if akt.id == "prisma":
					_farbe(k, BUNT[i].lerp(Color.WHITE, an * 0.4), 0.7 if _rang(i) < int(akt.n) or ende_t >= 0.0 else 0.3 + 0.5 * an)
				else:
					_farbe(k, Color(1.0, 0.8, 0.2), 0.35 if _rang(i) < int(akt.n) or ende_t >= 0.0 else 0.1)
		"laub":
			tl.haufen.scale = Vector3(1.25 + 0.4 * weich, 1.25 * (1.0 - 0.85 * weich), 1.25 + 0.4 * weich)
			if ende_t >= 0.0:
				tl.wer.position.y = 0.1 + absf(sin(uhr * 8.0)) * 0.3
		"hase":
			var los := maxf(0.0, float(tl.wer.get_meta("los", 0.0)) - delta * 1.6)
			tl.wer.set_meta("los", los)
			tl.wer.position.y = sin(los * PI) * (0.3 + 0.9 * weich) if ende_t < 0.0 else absf(sin(uhr * 4.0)) * 1.6
			if los <= 0.0 and ende_t < 0.0:
				tl.wer.scale.y = 1.0 - 0.06 * absf(sin(uhr * 3.0))
		"stiefel":
			tl.ding.position.y = -0.6 + 0.6 * weich
			tl.ding.rotation.z = 0.12 * sin(uhr * 5.0) * (1.0 - weich)
			if ende_t >= 0.0:
				tl.ding.rotation.z = minf(1.3, ende_t * 3.0)
				tl.wer.position = Vector3(0, absf(sin(uhr * 6.0)) * 0.4, -0.9)
		"mond":
			tl.wer.position.y = 1.2 + 2.6 * weich + 0.05 * sin(uhr * 2.0)
			tl.wer.rotation.z = 0.1 * sin(uhr * 1.3)
			tl.seil.scale.y = maxf(0.1, 9.0 - tl.wer.position.y - 0.8)
			tl.griff.position.y = 1.35 - 0.5 * weich
			tl.zug.scale.y = 9.0 - tl.griff.position.y
		"zaehl":
			var zahl := 3 + int(akt.x[0])
			var u := fposmod(uhr, 0.9 * zahl + 3.0)
			var k := int(u / 0.9)
			var v := fmod(u, 0.9) / 0.6
			var oben_ := k < zahl and v < 1.0
			tl.wer.position = Vector3(0.9 * sin(k * 2.3), sin(v * PI) * 2.7 - 0.5 if oben_ else -1.0, 2.0)
			if ende_t >= 0.0:
				tl.wer.position = Vector3(0, 0.1 + absf(sin(uhr * 6.0)) * 0.4, 0.6)
			elif oben_ and v - delta / 0.6 <= 0.0:
				ton("quak", punkt(), 0.0, 1.0)
		"raetsel":
			tl.wer.rotation.z = 0.12 * sin(uhr * 1.7)
		"taler":
			for i in 3:
				tl["k%d" % i].rotation.y = 0.35 * sin(uhr * 1.1 + i)
				if ende_t >= 0.0 and i == int(akt.x[0]):
					tl["k%d" % i].position.y = 1.35 + 0.25 * sin(ende_t * 3.0)
					tl["k%d" % i].rotation.y = ende_t * 5.0
			if ende_t < 0.0 and fmod(uhr, 2.6) < delta:
				main.chips(node.to_global(_platz(int(akt.x[0])) + Vector3(0, 1.2, -0.2)), Color(1.0, 1.0, 0.85), 7)
				ton("pling", punkt(), -8.0, 1.6)
		"fisch":
			var t := fposmod(uhr, TAKT)
			var h := sin(clampf((t - 1.75) / 1.4, 0.0, 1.0) * PI)
			tl.wer.position.y = 0.35 + 1.7 * h
			tl.wer.rotation.z = lerpf(1.2, -1.2, clampf((t - 1.75) / 1.4, 0.0, 1.0))
			tl.wer.visible = h > 0.02
			if t > 1.75 and t - delta <= 1.75:
				ton("spritz", punkt(), -4.0, 1.2)
				main.chips(punkt() + Vector3(0, 1.1, 0), Color(0.5, 0.8, 1.0), 8)
		"lampen":
			for i in 4:
				var hell: float = lerpf(tl["l%d" % i].light_energy, 2.6 if int(akt.n) & (1 << i) else 0.0, minf(1.0, delta * 5.0))
				tl["l%d" % i].light_energy = hell
				_farbe(tl["k%d" % i], Color(0.13, 0.1, 0.12), 0.86 * (1.0 - hell / 2.6))
		"chor":
			if gespielt >= 0 and gespielt < 4 and spiel_t > 0.6 + 0.62 * gespielt:
				_kling(int(akt.x[gespielt]))
				gespielt += 1
			for i in 4:
				var fr: MeshInstance3D = tl["k%d" % i]
				var an := maxf(0.0, float(fr.get_meta("an", 0.0)) - delta * 2.0)
				if ende_t >= 0.0:
					an = 0.5 + 0.5 * sin(ende_t * 6.0 + i * 1.6)
				fr.set_meta("an", an)
				_farbe(fr, BUNT[i], 0.3 + 0.5 * an)
				fr.scale = Vector3.ONE * (2.4 + 0.5 * i) * (1.0 + 0.25 * an)
		"spross":
			tl.busch.scale = Vector3.ONE * (0.05 + 0.85 * weich)
			tl.platte.scale = Vector3.ONE * 8.0 * (1.0 + 0.04 * sin(uhr * 4.0))
		"wicht":
			tl.wer.position = Vector3(0, 0, 1.3 - 2.0 * weich)
			if ende_t >= 0.0:
				tl.wer.position.y = absf(sin(uhr * 7.0)) * 0.25
		"schlaf":
			fig.arm_l.rotation.x = 1.5 if ende_t < 0.0 else 0.2
			fig.arm_r.rotation.x = 1.5 if ende_t < 0.0 else 0.2
			fig.k.rotation.x = lerpf(fig.k.rotation.x, 0.0 if ende_t < 0.0 else PI / 2, minf(1.0, delta * 3.0))
			fig.k.position.y = 0.25 if ende_t >= 0.0 else 0.0
	if art() == "bring":
		_tragen_bild(delta)


func _tragen_bild(delta: float) -> void:
	var d: MeshInstance3D = tl.ding
	var p := _getragen()
	var ziel: Vector3 = akt.o[0] + Vector3(0, {"ei": 0.0, "torte": 0.72, "stern": 0.4 + 0.08 * sin(uhr * 2.0)}[akt.id], 0)
	if ende_t >= 0.0:
		ziel = akt.o[1] + Vector3(0, {"ei": 1.45, "torte": 1.75, "stern": 3.6 + maxf(0.0, ende_t - 1.5) * 1.6}[akt.id], 0)
	elif p:
		ziel = p.global_position + Vector3(0, 2.25, 0)
	d.global_position = ziel if p and ende_t < 0.0 else d.global_position.lerp(ziel, minf(1.0, delta * 6.0))
	if akt.id == "stern":
		d.rotation.y += delta * 1.5
	if akt.id == "torte":
		tl.gast.arm_l.rotation.x = 2.6 if ende_t >= 0.0 or p else 0.3
		tl.gast.arm_r.rotation.x = 2.6 if ende_t >= 0.0 or p else 0.3


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if node == null or akt.is_empty() or int(akt.e) == 1:
		return []
	var d: Node = n.d
	match art():
		"zieh":
			return [0] if d.schaut(punkt() + Vector3(0, 1.0, 0), 4.2, 0.6) else []
		"bring":
			return [0] if int(akt.x[0]) == 0 and d.schaut(punkt() + Vector3(0, 0.6, 0), 3.6, 0.7) else []
		"raten", "reihe":
			for i in 3 if art() == "raten" else 4:
				if (art() == "raten" or _rang(i) >= int(akt.n)) and d.schaut(node.to_global(_platz(i) + Vector3(0, 0.6, 0)), 4.4, 0.93):
					return [i]
			return []
	return super()


func spuerbar() -> Array:
	return [akt.o[1]] if not akt.is_empty() and int(akt.e) == 0 and _getragen() == main.local_player else super()


# ---------------------------------------------------------------- Prüfen

## was ein Spieler als Nächstes tippen müsste
func _probe_zug(i: int) -> int:
	match art():
		"raten":
			return int(akt.x[0]) if i > 0 else (int(akt.x[0]) + 1) % 3
		"reihe":
			return range(4).filter(func(j): return _rang(j) == (int(akt.n) if i != 2 else 3))[0]
		"zieh":
			return 0
	return i


func _probe_schritt(i: int) -> bool:
	var lp: Node3D = main.local_player
	match art():
		"huepf":
			lp.global_position = punkt() + Vector3(0, 1.0 if i % 2 else 0.0, 0)
			_spruenge()
			return true
		"bring":
			if int(akt.x[0]) == 0:
				lp.global_position = punkt()
				_spruenge()
				bitte(1, "tun", 0)
				if akt.id == "torte" and i == 0:  # ein Hüpfer, und sie liegt wieder am Anfang
					lp.global_position.y = 1.0
					_spruenge()
					if int(akt.x[0]) != 0:
						_fertig("Test falsch")
			else:
				lp.global_position = akt.o[1]
				_host_szene()
			return true
	return false
