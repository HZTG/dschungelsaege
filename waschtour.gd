extends Node
## Update 217: was Ronny unterwegs anstellt. Alle paar Minuten sucht der Host jemanden aus, dann kommt Ronny wirklich vorbei:
## - klau: schleicht sich an, nimmt etwas mit und rennt im Kreis. Fangen gibt Finderlohn, sonst bringt er es gelangweilt zurück. Es fehlt nie etwas.
## - bass: gibt ein Solo, mitten im Wald oder im Camp. Wer zuhört, hat danach einen Ohrwurm (schneller). Klatschen lohnt sich.
## - aerger: steht mit einem frechen Schild hinter Opa, Berta oder einem Spieler
## - hilfe: nagt im Wald den Baum an, den du gerade vor dir hast
## - mantel: ein sehr großer, sehr seltsamer Kunde will im Camp Fisch kaufen
## - laster: einmal am Tag darf er den Holzlaster fahren. Alle können mitfahren, aber nur schreien
## Host schickt los_fx (was, wer, wo, Nummer), jeder Rechner spielt es selbst. Nur wenn er unterwegs ist, wird gerechnet.

const FIGUR := preload("res://waschfigur.gd")
const WEG := preload("res://fahrer_weg.gd")
const LAUF := [0, 0, 7, 0, 5, 7, 10, 7, 12, 10, 7, 5, 3, 5, 7, 0]
## [Datei, Netz, Größe, was fehlt, Spruch beim Zurückbringen]
const BEUTE := [["affendorf", "Quatsch2", 0.8, "deinen Stiefel", "Dein Stiefel riecht. Hier, nimm ihn."], ["wasch217", "WbDose", 0.5, "deine Keksdose", "Leer. Das ist Betrug. Zurück damit."],
	["wasch217", "WbSocken", 0.9, "deine Socken", "Beide links. Nicht mein Stil."], ["dorf", "Brot", 1.6, "dein Pausenbrot", "Hab nur einmal abgebissen. Zweimal."], ["affendorf", "PappFisch", 0.8, "deinen Pappfisch", "Schmeckt nach Pappe. Komisch."]]
const FRECH := {"opa": ["Baujahr: Stein", "Schnarcht in drei Sprachen", "Vorsicht, frisch gestrichen"], "berta": ["Backt besser, als sie singt", "Hier gibt es Kekse. Pssst.", "Meine Lieblingsfeindin"],
	"ich": ["Dieser Mensch riecht nach Axt", "Zu verschenken. Selbst abholen.", "Der Bart ist nur angeklebt", "Hat heute schon ZWEI Bäume geschafft"]}
## Verkleidung: [Name, Aussehen, Bart]
const KUNDEN := [["Herr Zwei ... äh, Herr Müller", {"hut": 0, "bl": 5}, true], ["Doktor Langmann", {"hut": 1, "bl": 2}, false], ["Baronin von Oben", {"hut": 10, "bl": 4}, false], ["Onkel Ganznormal", {"hut": 7, "bl": 3}, true]]
const FRAGEN := ["[E] Nach dem Namen fragen", "[E] Fragen, warum der Bauch niest", "[E] Den Pappfisch verkaufen"]
const DAUER := {"klau": 34.0, "bass": 34.0, "aerger": 22.0, "hilfe": 24.0, "mantel": 95.0, "laster": 260.0}
const TUER := Vector3(-2.0, 0, -2.6)
const FANG := 2.6

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var ev := {}                 # {art, id, o, nr, t, ...}
var naechst := 300.0          # Host: Sekunden bis zum nächsten Auftritt
var heute := {}              # Host: art -> Camp-Tag, an dem es zuletzt kam (mantel und laster höchstens jeden sechsten Tag)
const SELTEN_TAGE := 6
var ding: MeshInstance3D     # was er in den Pfoten hat
var bass: MeshInstance3D
var mantel: Node3D
var unten: Node3D            # der Untere im Mantel
var bart: MeshInstance3D
var s := 0.0                 # Laster: Stelle auf dem Weg
var tempo := 0.0
var schlag := -1
var schrei_t := 0.0


func haus() -> Node:
	return fk.waschhaus


func er() -> Node3D:
	return haus().er


func bauen() -> void:
	pass


func am_steuer() -> bool:
	return main.laster != null and main.laster.helfer == main.laster.RONNY


# ---------------------------------------------------------------- Host: wann, was, bei wem

func _host(delta: float) -> void:
	if ev.is_empty():
		naechst -= delta
		if naechst > 0.0:
			return
		naechst = randf_range(600.0, 1000.0)  # Adrian 29.12.: "Die ganzen Ereignisse passieren auch schon viel zu oft"
		if haus().node == null or haus().ruhig() or haus().wer_hat != "" or fk.waschraub.laeuft():
			return
		var wer: Array = main.players_node.get_children().filter(func(p): return p.bekannt() and main._flat(p.global_position).distance_to(main._flat(haus().node.global_position)) > 34.0 and main.laster.platz_von(p.peer_id) < 0 and p.global_position.y < 4.0)
		if not wer.is_empty() and not fk.im_lied():
			los(wer.pick_random())
		return
	if ev.art == "laster":
		_lenken(delta)
	elif ev.t > float(DAUER[ev.art]):
		aus_fx.rpc()


func los(p: Node3D, art := "") -> void:
	var o: Vector3 = main._flat(p.global_position)
	var im_camp: bool = o.distance_to(main._flat(main.FIRE_POS)) < 62.0
	var tag: int = haus().tag()
	if art == "":
		var l := ["klau", "klau", "bass", "aerger", "aerger"] if im_camp else ["klau", "bass", "hilfe", "hilfe", "hilfe", "aerger"]
		if im_camp and tag - int(heute.get("mantel", -99)) >= SELTEN_TAGE:
			l.append("mantel")
		if im_camp and tag - int(heute.get("laster", -99)) >= SELTEN_TAGE and laster_frei():
			l.append("laster")
		l = main.ereignisse.waehle("wasch", l)
		if l.is_empty():
			return
		art = l.pick_random()
		if not main.ereignisse.darf("wasch:" + art):
			naechst = 20.0
			return
	var nr := randi() % 1000
	match art:
		"hilfe":
			var b: int = _baum(p)
			if b < 0:
				art = "bass"
			else:
				nr = b
				o = main.tree_pos(b)
		"aerger":
			var opfer := "ich"
			for k in ["opa", "berta"]:
				if im_camp and randf() < 0.6 and _opfer(k, p.peer_id) and main._flat(_opfer(k, p.peer_id).global_position).distance_to(o) < 40.0:
					opfer = k
			nr = ["ich", "opa", "berta"].find(opfer) + 3 * (randi() % 60)
	if art == "bass":
		o = _frei_bei(o)
	if art in ["mantel", "laster"]:
		heute[art] = tag
	if art == "laster":
		s = 0.0
		tempo = 0.0
	los_fx.rpc(art, p.peer_id, o, nr)


## Ein freies Fleckchen fünf Schritte weiter, ohne Baum darauf
func _frei_bei(o: Vector3) -> Vector3:
	var a0 := randf() * TAU
	for i in 8:
		var a := a0 + i * TAU / 8.0
		var q := o + Vector3(cos(a), 0, sin(a)) * 5.0
		if main._trees_near(q, 1.0).is_empty() and main.lplan.flaeche(q) == "":
			return q
	return o + Vector3(3.0, 0, 0)


func _baum(p: Node3D) -> int:
	var l: Array = main._trees_near(p.global_position, 11.0).filter(func(i): return int(main.t_size[i]) < 2 and int(main.t_zone[i]) > 0)
	l.sort_custom(func(a, b): return main.tree_pos(a).distance_squared_to(main._flat(p.global_position)) < main.tree_pos(b).distance_squared_to(main._flat(p.global_position)))
	return l[0] if not l.is_empty() else -1


func _opfer(k: String, id: int) -> Node3D:
	match k:
		"opa":
			return main.dorf.opa if main.dorf.opa and main.dorf.opa.visible else null
		"berta":
			return main.dorf.berta if main.dorf.berta and main.dorf.berta.is_visible_in_tree() else null
	return main._player(id)


@rpc("authority", "call_local", "reliable")
func los_fx(art: String, id: int, o: Vector3, nr: int) -> void:
	_weg()
	ev = {"art": art, "id": id, "o": o, "nr": nr, "t": 0.0, "ph": 0, "pt": 0.0, "n": 0}
	if er() == null or haus().node == null:
		return
	haus().nimm("tour")
	var p: Node3D = main._player(id)
	var ich: bool = id == main._my_id()
	var start := o + Vector3(9, 0, 9)
	if p:
		start = main._flat(p.global_position) + Basis(Vector3.UP, p.yaw) * Vector3(2.0, 0, 13.0)
	match art:
		"mantel":
			start = haus().welt(Vector3(0.6, 0, -3.2))
			_mantel_an(KUNDEN[nr % KUNDEN.size()])
		"laster":
			start = main._flat(main.laster.node.global_transform * TUER)
			if ich or fk.nah(main.laster.node, 90.0):
				main.notify_local("Ronny steht am Holzlaster und hält einen Führerschein hoch. Er ist aus Pappe.")
	er().global_position = start
	er().still()


@rpc("authority", "call_local", "reliable")
func aus_fx() -> void:
	_weg()


func _weg() -> void:
	if ding:
		ding.visible = false
	if bass:
		bass.visible = false
	if mantel:
		mantel.queue_free()
		mantel = null
		unten.queue_free()
		unten = null
		bart.queue_free()
		if er():
			er().k.position = Vector3.ZERO
			for g in ["ArmL", "ArmR", "LegL", "LegR"]:
				er().teile[g].visible = true
			er().schild.hand = Vector3(-0.45, 1.62, -0.05)
			er().anziehen(haus().look())
	if ev.get("art", "") == "laster" and am_steuer():
		main.laster.helfer = -1
	if not ev.is_empty() and haus().wer_hat == "tour":
		haus().nimm("")
	ev = {}


# ---------------------------------------------------------------- Alle Rechner

func _process(delta: float) -> void:
	if not main.in_game:
		return
	if not ev.is_empty():
		ev.t += delta
		ev.pt += delta
		if er() and haus().node:
			_spielen(delta)
	if multiplayer.is_server():
		_host(delta)


func _phase(n: int) -> void:
	ev.ph = n
	ev.pt = 0.0


func _in_pfote(glb: String, netz: String, gr: float) -> void:
	if ding == null:
		ding = MeshInstance3D.new()
		ding.position = Vector3(0, 2.0, -0.1)
		er().add_child(ding)
	ding.mesh = main.glb_mesh("res://models/%s.glb" % glb, netz)
	ding.scale = Vector3.ONE * gr
	ding.visible = true


func _spielen(delta: float) -> void:
	var f := er()
	var p: Node3D = main._player(int(ev.id))
	if p == null and ev.art != "laster":
		if multiplayer.is_server():
			aus_fx.rpc()
		return
	var nah: bool = fk.nah(f, 60.0)
	match ev.art:
		"klau":
			_klau(f, p, delta)
		"bass":
			_bass(f, delta)
		"aerger":
			_aerger(f, delta)
		"hilfe":
			_hilfe(f, delta)
		"mantel":
			_kunde(f, p, delta)
			return
		"laster":
			_am_laster(f, delta)
			return
	if nah:
		f.bewegen(delta, str(ev.get("pose", "")))


func _klau(f: Node3D, p: Node3D, delta: float) -> void:
	var b: Array = BEUTE[int(ev.nr) % BEUTE.size()]
	var pp: Vector3 = main._flat(p.global_position)
	var zu := f.global_position.distance_to(pp)
	match int(ev.ph):
		0:   # schleicht sich an
			ev.pose = "schleicht"
			f.geh(pp, 3.4 if zu < 8.0 else 6.5, delta, true)
			if zu < 1.3 or ev.pt > 8.0:
				_phase(1)
				ev.pose = "traegt"
				_in_pfote(b[0], b[1], b[2])
				f.global_position = pp + (f.global_position - pp).limit_length(1.6)
				main.play_sfx("pop", f.global_position, -2.0, 1.3)
				main.play_sfx("kicher", f.global_position, -5.0, 1.3)
				if p == main.local_player:
					main.notify_local(tr("Ronny hat %s! Fang ihn!") % tr(b[3]))
		1:   # rennt Haken
			var w: float = float(ev.nr) + ev.pt * 0.85
			var r := 5.0 + 2.2 * sin(ev.pt * 1.3)
			f.geh(pp + Vector3(cos(w), 0, sin(w)) * r, 6.2 if zu < 5.5 else 7.5, delta, true)
			if ev.pt > 16.0:
				_phase(2)
		2:   # langweilig, bringt es zurück
			ev.pose = "traegt"
			if zu > 1.7:
				f.geh(pp, 6.0, delta, true)
			elif not ev.has("satz"):
				ev["satz"] = true
				_zurueck(f, str(b[4]))
				if multiplayer.is_server():
					haus().fund(1)
					main._give(int(ev.id), "harz", 1)
			else:
				f.schau(pp, delta)
		3:   # erwischt
			f.schau(pp, delta)


func _zurueck(f: Node3D, satz: String) -> void:
	ev.pose = ""
	if ding:
		ding.visible = false
	f.sagen(tr(satz), 5.0)
	main.chips(f.global_position + Vector3(0, 1.5, 0), Color(1, 0.9, 0.5), 10)


func _bass(f: Node3D, delta: float) -> void:
	if int(ev.ph) == 0:
		if f.geh(ev.o, 6.0, delta, true) or ev.pt > 9.0:
			_phase(1)
			f.global_position = ev.o
			if bass == null:
				bass = fk.teil(f, "dorf", "Kontrabass", Vector3(0.3, 0, -0.44))
				bass.rotation = Vector3(0.1, 0, 0.32)
			bass.visible = true
			ev.pose = "bass"
		return
	if int(ev.ph) == 1:
		f.schau(main.local_player.global_position, delta * 0.5)
		var k := int(ev.pt / 0.3)
		if k != schlag:
			schlag = k
			if k % 2 == 0 or k % 8 in [3, 7]:
				main.play_sfx("kontrabass", f.global_position, -2.0, pow(2.0, (LAUF[(k / 2 + int(ev.nr)) % LAUF.size()] - 3) / 12.0), true)
			if k % 8 == 0:
				main.chips(f.global_position + Vector3(0, 2.2, 0), Color.from_hsv(randf(), 0.5, 1.0), 4)
		if ev.pt > 18.0:
			_phase(2)
			bass.visible = false
			ev.pose = ""
			f.sagen(tr(["Das war Kunst. Applaus, bitte.", "Das nächste Stück heißt: Nochmal.", "Geklaut von mir selbst. Klatschen!"][int(ev.nr) % 3]), 9.0)
			if multiplayer.is_server():
				for q in main.players_node.get_children():
					if f.global_position.distance_to(main._flat(q.global_position)) < 14.0:
						fk.buff(q.peer_id, "ohrwurm", 240.0)


func _aerger(f: Node3D, delta: float) -> void:
	var k: String = ["ich", "opa", "berta"][int(ev.nr) % 3]
	var o := _opfer(k, int(ev.id))
	if o == null:
		return
	var y: float = o.yaw if k == "ich" else o.global_rotation.y
	var ziel: Vector3 = main._flat(o.global_position) + Basis(Vector3.UP, y) * Vector3(1.1, 0, 1.0)
	match int(ev.ph):
		0:
			ev.pose = "schleicht"
			if f.geh(ziel, 7.0 if f.global_position.distance_to(ziel) > 6.0 else 3.6, delta, true) or ev.pt > 9.0:
				f.global_position = ziel
				_phase(1)
				ev.pose = ""
				f.sagen(tr(FRECH[k][int(ev.nr) / 3 % FRECH[k].size()]), 7.0)
				if k == "ich" and o == main.local_player:
					main.play_sfx("kicher", f.global_position, -4.0, 1.3)
		1:
			f.geh(ziel, 8.0, delta)
			f.global_rotation.y = lerp_angle(f.global_rotation.y, y, minf(1.0, delta * 8.0))
			if ev.pt > 7.0:
				_phase(2)
				if k != "ich":
					main.float_text(o.global_position + Vector3(0, 2.6, 0), tr("He! Was steht da?"), Color(1, 0.85, 0.5), 48)
				main.play_sfx("kicher", f.global_position, -3.0, 1.2)
				ev.pose = "lacht"
		2:
			if ev.pt > 1.6:
				ev.pose = ""
				f.geh(main._flat(o.global_position) + Basis(Vector3.UP, y) * Vector3(6.0, 0, 26.0), 7.5, delta, true)
				if not ev.has("satz"):
					ev["satz"] = true
					f.sagen(tr("Ich war's nicht! Das Schild war's!"), 4.0)


func _hilfe(f: Node3D, delta: float) -> void:
	var p: Node3D = main._player(int(ev.id))
	var zum: Vector3 = main._flat(p.global_position) - ev.o
	var ziel: Vector3 = ev.o + zum.rotated(Vector3.UP, 1.1).normalized() * (main.tree_r(int(ev.nr)) + 0.55)
	match int(ev.ph):
		0:
			if f.geh(ziel, 7.0, delta, true) or ev.pt > 8.0:
				f.global_position = ziel
				_phase(1)
				ev.pose = "nagt"
				if p == main.local_player:
					main.notify_local("Ronny hilft! Er nagt deinen Baum an. Gefragt hast du ihn nicht.")
		1:
			f.schau(ev.o, delta)
			if fmod(ev.pt, 0.35) < delta:
				main.chips(ev.o + (ziel - ev.o).normalized() * main.tree_r(int(ev.nr)) + Vector3(0, 0.9, 0), Color(0.75, 0.55, 0.32), 6)
				main.play_sfx("ratter", f.global_position, -10.0, randf_range(1.4, 1.8))
			if ev.pt > 6.5:
				_phase(2)
				ev.pose = ""
				f.sagen(tr(["Zähne sind auch nur Äxte. Rest ist deiner.", "Bitte. Schmeckt nach Regal.", "Halb durch. Halber Lohn, bitte."][int(ev.nr) % 3]), 6.0)
				if multiplayer.is_server():
					hilfe_wirkt()
		2:
			f.schau(p.global_position, delta)


## Host: der Baum hat danach nur noch ein Drittel, fallen muss er durch dich
func hilfe_wirkt() -> void:
	var i := int(ev.nr)
	if i < 0 or i >= main.t_state.size() or main.t_state[i] != 0:
		return
	main.t_hp[i] = maxf(1.0, main.t_hp[i] / 3.0)
	main.set_tree_hp.rpc(i, main.t_hp[i])
	main._give(int(ev.id), "harz", 1)


# ---------------------------------------------------------------- Zwei Waschbären im Mantel

func _mantel_an(k: Array) -> void:
	var f := er()
	f.anziehen(FIGUR.RONNY.merged(k[1], true))
	mantel = Node3D.new()
	f.add_child(mantel)
	fk.teil(mantel, "wasch217", "WbMantel", Vector3.ZERO)
	for g in ["ArmL", "ArmR", "LegL", "LegR"]:
		f.teile[g].visible = false
	unten = FIGUR.neu(main, haus().node, FIGUR.RONNY.merged({"ob": 2, "bl": 7, "ho": 0, "sc": 1}, true))
	bart = fk.teil(f.teile.Head, "wasch217", "WbFalscherBart", Vector3(0, -0.17, -0.44), 0.0, 1.0)
	bart.visible = k[2]
	f.schild.hand = Vector3(-1.5, 1.3, -0.7)   # neben dem Zylinder, sonst verdeckt er die Schrift


func _kunde(f: Node3D, p: Node3D, delta: float) -> void:
	var k: Array = KUNDEN[int(ev.nr) % KUNDEN.size()]
	var wank := sin(ev.t * 3.1)
	if int(ev.ph) == 0:   # kommt vom Tor herein und sucht sich den Holzfäller
		var ziel: Vector3 = main._flat(p.global_position)
		if f.global_position.distance_to(ziel) < 2.6 or ev.pt > 45.0:
			_phase(1)
			if ev.t > 45.0:
				f.global_position = ziel + Vector3(2.0, 0, 0)
			f.sagen(tr("GUTEN TAG. ICH BIN EIN MENSCH. EINEN FISCH BITTE."), 30.0)
			main.play_sfx("trillerpfeife", f.global_position, -12.0, 0.6)
			if p == main.local_player:
				main.notify_local("Ein sehr großer, sehr seltsamer Kunde will Fisch kaufen.")
		else:
			f.geh(ziel, 4.4, delta, true)
	elif int(ev.ph) == 1:
		f.schau(p.global_position, delta)
		if ev.pt > 40.0:
			_umfallen(false)
	else:
		_nach_dem_fall(f, delta)
		return
	var lauf: bool = f.tempo > 0.2
	unten.tempo = f.tempo
	f.bewegen(delta, "")
	f.k.position = Vector3(0.07 * wank, 1.2 + 0.03 * absf(wank), 0)
	mantel.rotation = Vector3(0, 0, 0.07 * wank * (1.6 if lauf else 0.7))
	f.k.rotation.z = mantel.rotation.z * 1.6
	unten.global_transform = f.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.2))
	unten.bewegen(delta, "traegt")
	unten.teile.ArmL.visible = false
	unten.teile.ArmR.visible = false
	unten.teile.Torso.visible = false      # sein runder Bauch passt nicht in den Mantel, nur das Gesicht schaut heraus
	if ev.has("niest"):
		ev.niest -= delta
		unten.k.position.z = -0.12 * maxf(0.0, sin(ev.niest * 12.0))
		if ev.niest <= 0.0:
			ev.erase("niest")


func _umfallen(verkauft: bool) -> void:
	_phase(2 if verkauft else 3)
	var f := er()
	f.k.position = Vector3(0, 0, 0)
	for g in ["ArmL", "ArmR", "LegL", "LegR"]:
		f.teile[g].visible = true
	unten.teile.ArmL.visible = true
	unten.teile.ArmR.visible = true
	unten.teile.Torso.visible = true
	f.schild.hand = Vector3(-0.45, 1.62, -0.05) * FIGUR.GR
	mantel.rotation = Vector3(-PI / 2, 0.4, 0)
	mantel.reparent(haus().node)
	mantel.position.y = 0.42
	mantel.scale = Vector3(1, 1, 0.35)
	bart.visible = false
	main.play_sfx("scheppern", f.global_position, -6.0, 1.3)
	main.play_sfx("boing", f.global_position, -4.0)
	main.chips(f.global_position + Vector3(0, 1.2, 0), Color(0.6, 0.5, 0.38), 16)
	f.global_position += f.global_basis * Vector3(0.9, 0, 0.3)
	unten.global_position += f.global_basis * Vector3(-0.9, 0, 0.3)
	f.sagen(tr("WIR WAREN NIE HIER. Danke für den Fisch!" if verkauft else "Dann eben kein Fisch. Unhöflich!"), 5.0)
	unten.sagen(tr("Ich war der Bauch!"), 5.0)
	if verkauft:
		_in_pfote("affendorf", "PappFisch", 0.9)


func _nach_dem_fall(f: Node3D, delta: float) -> void:
	if ev.pt < 2.2:
		f.bewegen(delta, "lacht")
		unten.bewegen(delta, "winkt")
		return
	for x in [[f, 5.0], [unten, -5.0]]:
		x[0].geh(Vector3(-66.0, 0, 266.0 + x[1] * 0.2) if ev.pt > 3.2 else x[0].global_position + Vector3(x[1], 0, 0), 7.0, delta, true)
		x[0].bewegen(delta, "traegt" if x[0] == f and int(ev.ph) == 2 else "")
	if ev.pt > 9.0 and multiplayer.is_server():
		aus_fx.rpc()


# ---------------------------------------------------------------- Waschbär am Steuer

func laster_frei() -> bool:
	var la: Node = main.laster
	if la == null or la.node == null or main.unlocked_zone < 2 or not main.baustellen.steht("holzhof") or main.is_night():
		return false
	var d: Dictionary = main.berufe.fahrer.d()
	return la.fahrer == 0 and la.helfer < 0 and la.beifahrer == 0 and la.spur.is_empty() and int(d.ph) == 0 and float(d.s) == 0.0


func _lenken(delta: float) -> void:
	var la: Node = main.laster
	match int(ev.ph):
		0:   # wartet, dass jemand mitwill
			if ev.pt > 70.0 or not laster_frei():
				aus_fx.rpc()
		1:
			if ev.pt > 9.0 or [la.beifahrer].filter(func(i): return i != 0).size() + la.hinten.size() >= main.players_node.get_child_count():
				steuer_fx.rpc(2)
		2:
			WEG.bereit(main)
			var dort: Transform3D = WEG.ort(minf(WEG.n() - 1, s + 7.0 + tempo * 2.6))
			var frei: bool = main.berufe.fahrer._frei(dort, delta)
			var v: float = minf(WEG.tempo[int(s)] * 1.55, 12.0) if frei else 0.0
			tempo = move_toward(tempo, v, (5.0 if v > tempo else 14.0) * delta)
			s = minf(WEG.n() - 1, s + tempo * delta / WEG.SCHRITT)
			var rand: float = clampf(minf(s, WEG.n() - 1 - s) / 30.0, 0.0, 1.0) * clampf(tempo / 6.0, 0.0, 1.0)
			var t: Transform3D = WEG.ort(s)
			t = t * Transform3D(Basis(Vector3.UP, 0.09 * sin(s * 0.16) * rand), Vector3(0.3 * sin(s * 0.11) * rand, 0, 0))   # Schlangenlinie
			la.stellen(t, tempo * (-1.0 if WEG.rueck[mini(int(s) + 1, WEG.n() - 1)] else 1.0), delta)
			if s >= WEG.n() - 1.05 or ev.t > DAUER.laster:
				_ankommen()
		3:
			if ev.pt > 7.0:
				aus_fx.rpc()


func _ankommen() -> void:
	var la: Node = main.laster
	la.stellen(WEG.ort(WEG.n() - 1), 0.0, 1.0)
	var mit: Array = [la.beifahrer] + la.hinten
	for id in mit:
		if id != 0:
			fk.buff(id, "bonbon", 240.0)
			main._give(id, "honig", 1)
	if mit.any(func(i): return i != 0):
		main.money += fk.preis(5.0)
		main._send_team(0, "Ronny hat eingeparkt. Alle leben, sogar der Laster. Es gibt Trinkgeld fürs Schreien!")
	la.besetzt.rpc(0, 0, [])
	steuer_fx.rpc(3)
	haus().fund(1)


## 1 = er steigt ein, 2 = es geht los, 3 = angekommen
@rpc("authority", "call_local", "reliable")
func steuer_fx(n: int) -> void:
	if ev.get("art", "") != "laster":
		return
	_phase(n)
	main.laster.helfer = main.laster.RONNY if n < 3 else -1
	if er() == null:
		return
	match n:
		1:
			er().sagen(tr("Einsteigen! Wo ist hier die Hupe? Egal!"), 6.0)
		2:
			er().sagen(tr("Ich fahre nur nach Gefühl. Meistens Hunger."), 5.0)
			main.laster.hupen()
		3:
			main.play_sfx("fanfare", main.laster.node.global_position, -5.0)
			main.confetti_at(main.laster.node.global_position + Vector3(0, 4, 0))
			er().sagen(tr("Eingeparkt! Fast gerade! Fast auf dem Parkplatz!"), 7.0)


func _am_laster(f: Node3D, delta: float) -> void:
	var la: Node = main.laster
	match int(ev.ph):
		0:
			f.schau(main.local_player.global_position, delta)
			if f.rede <= 0.0:
				f.sagen(tr(["ICH HABE EINEN FÜHRERSCHEIN. (geklaut)", "Wer will mit? Ich kann das. Glaube ich.", "Bremsen werden überschätzt."][int(ev.t / 6.0) % 3]), 5.5)
			f.bewegen(delta, "")
		3:
			f.global_position = main._flat(la.node.global_transform * TUER)
			f.bewegen(delta, "tanzt")
		_:
			f.global_transform = la.node.global_transform * Transform3D(Basis.IDENTITY, la.SITZ[0] + Vector3(0, -0.28, 0))
			f.bewegen(delta, "lenkt")
			f.schild.hand = Vector3(-0.75, 1.9, 0)
			_schreien(delta)
	if int(ev.ph) in [0, 3]:
		f.schild.hand = Vector3(-0.45, 1.62, -0.05) * FIGUR.GR


func _schreien(delta: float) -> void:
	schrei_t -= delta
	var me: int = main._my_id()
	if main.laster.platz_von(me) > 0 and Input.is_action_just_pressed("jump") and schrei_t <= 0.0 and main.local_player._playing():
		schrei_t = 0.5
		req_schrei.rpc()
	if int(ev.ph) == 2 and er().rede <= 0.0 and fmod(ev.pt, 8.0) < delta:
		er().sagen(tr(["Links ist da, wo der Daumen rechts ist!", "War das ein Schild? War!", "Schrei leiser, ich lenke!", "Der Baum hat angefangen!", "Rückwärts kann ich auch. Pass auf.", "Was macht dieser Hebel? Ah. Nichts mehr."].pick_random()), 5.0)


@rpc("any_peer", "call_local", "unreliable")
func req_schrei() -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if p == null or headless or main.laster.platz_von(id) < 1 or not am_steuer():
		return
	main.play_sfx("huiii", p.global_position, -1.0, randf_range(0.9, 1.4))
	if fk.nah(p, 12.0):   # als Meldung: über dem Spieler soll nichts schweben
		main.notify_local("%s: \"%s\"" % [main._pname(id), tr(["AAAAAH!", "BREEEMSEN!", "MAMAAA!", "DAS IST EIN FUSSWEG!", "ICH WILL AUSSTEIGEN!"].pick_random())])


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if ev.is_empty() or er() == null:
		return []
	var f := er()
	match ev.art:
		"klau":
			if int(ev.ph) == 1 and fk.nah(f, FANG + 0.6) and main.overlay_kind == "":
				return ["wt_fang"]
		"bass":
			if int(ev.ph) == 2 and not ev.has("klatsch") and fk.schaut(f.global_position + Vector3(0, 1.2, 0), 6.0, 0.7):
				return ["wt_klatsch"]
		"mantel":
			if int(ev.ph) == 1 and fk.schaut(f.global_position + Vector3(0, 1.8, 0), 4.5, 0.75):
				return ["wt_frage"]
		"laster":
			if int(ev.ph) == 0 and fk.schaut(f.global_position + Vector3(0, 1.3, 0), 4.0, 0.7):
				return ["wt_laster"]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"wt_fang":
			return "[E] Ronny festhalten"
		"wt_klatsch":
			return "[E] Klatschen"
		"wt_laster":
			return "[E] Ronny fahren lassen (und mitfahren)"
	return FRAGEN[clampi(int(ev.get("n", 0)), 0, 2)]


func use(z: Array) -> void:
	req_tour.rpc_id(1, z[0])


@rpc("any_peer", "call_local", "reliable")
func req_tour(was: String) -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not multiplayer.is_server() or ev.is_empty() or p == null or er() and er().global_position.distance_to(main._flat(p.global_position)) > 9.0:
		return
	var nr := 0
	match was:
		"wt_fang":
			if ev.art != "klau" or int(ev.ph) != 1:
				return
			main.money += fk.preis(2.5)
			main._give(id, ["honig", "kokos", "melone"].pick_random(), 1)
			main._send_team(0, tr("%s hat Ronny erwischt! Er bezahlt den Finderlohn. Mit eurem Kleingeld.") % main._pname(id))
			haus().fund(1)
		"wt_klatsch":
			if ev.art != "bass" or int(ev.ph) != 2 or ev.has("klatsch"):
				return
			main._give(id, "banane", 1)
		"wt_frage":
			if ev.art != "mantel" or int(ev.ph) != 1:
				return
			nr = int(ev.n) + 1
			if nr == 3:
				main.money += fk.preis(6.0)
				main._send_team(0, tr("%s hat einen Fisch aus Pappe verkauft. An zwei Waschbären im Mantel. Bezahlt ist bezahlt!") % main._pname(id))
				haus().fund(1)
		"wt_laster":
			if ev.art != "laster" or int(ev.ph) != 0 or not laster_frei():
				return
			steuer_fx.rpc(1)
			main.laster.besetzt.rpc(0, id, [])
			return
		_:
			return
	tour_fx.rpc(was, id, nr)


@rpc("authority", "call_local", "reliable")
func tour_fx(was: String, id: int, nr: int) -> void:
	if ev.is_empty() or er() == null:
		return
	var f := er()
	match was:
		"wt_fang":
			_phase(3)
			_zurueck(f, ["Na gut. Du riechst nach Sieg. Und Schweiß.", "Ich wollte nur testen, ob du aufpasst.", "Mein Anwalt ist ein Dachs. Freu dich nicht zu früh."][int(ev.nr) % 3])
			main.play_sfx("quiek", f.global_position, -4.0)
			main.confetti_at(f.global_position + Vector3(0, 2, 0))
		"wt_klatsch":
			ev["klatsch"] = true
			ev.pose = "tanzt"
			main.play_sfx("applaus", f.global_position, -6.0)
			f.sagen(tr("Danke! Danke! Der Eintritt war eine Banane. Da, für dich."), 5.0)
			main.confetti_at(f.global_position + Vector3(0, 2, 0))
		"wt_frage":
			ev.n = nr
			if nr == 1:
				f.sagen(tr("Ich heiße %s. Das ist ein echter Name.") % tr(KUNDEN[int(ev.nr) % KUNDEN.size()][0]), 30.0)
			elif nr == 2:
				ev["niest"] = 0.8
				main.play_sfx("pusten", f.global_position, -1.0, 1.7)
				main.float_text(f.global_position + Vector3(0, 1.3, 0), tr("Hatschi!"), Color(1, 1, 1), 54)
				f.sagen(tr("Das war mein Bauch. Er ist erkältet. FISCH!"), 30.0)
			else:
				_umfallen(true)


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


func an_neuen(id: int) -> void:
	if not ev.is_empty() and ev.art != "laster":
		los_fx.rpc_id(id, ev.art, ev.id, ev.o, ev.nr)


func selbsttest() -> Array:
	var f := []
	var p: Node3D = main.local_player
	var alt: Dictionary = main.prog.get("wasch", {}).duplicate(true)
	var iv: Dictionary = main.inv.get(1, {}).duplicate()
	var geld: float = main.money
	WEG.bereit(main)
	if WEG.n() < 300 or WEG.ort(0.0).origin.distance_to(WEG.ort(WEG.n() - 1).origin) > 1.0:
		f.append("waschtour weg")
	for art in ["klau", "bass", "aerger", "mantel"]:
		los(p, art)
		if ev.get("art", "") != art:
			f.append("waschtour %s startet nicht" % art)
		if art == "klau":
			req_tour("wt_fang")
			if main.money != geld:
				f.append("waschtour fängt zu früh")
			ev.ph = 1
			req_tour("wt_fang")
			if main.money <= geld:
				f.append("waschtour fang")
		elif art == "mantel":
			ev.ph = 1
			for i in 3:
				req_tour("wt_frage")
				if er() == null:
					ev.n = i + 1
			if haus().funde() != int(alt.get("funde", 0)) + 2:
				f.append("waschtour mantel %d" % haus().funde())
		aus_fx()
	var b := _baum(p)
	if b >= 0:
		var hp: float = main.t_hp[b]
		ev = {"art": "hilfe", "nr": b, "id": 1}
		hilfe_wirkt()
		if main.t_hp[b] >= hp and hp > 1.0:
			f.append("waschtour hilfe")
		main.t_hp[b] = hp
		main.set_tree_hp.rpc(b, hp)
	ev = {}
	heute = {}
	main.prog["wasch"] = alt
	main.inv[1] = iv
	main.money = geld
	return f


func posen() -> void:
	var ma: Node = main
	var los_ := func(art: String, nr: int, ph: int, warte: float, wo: Vector3, hin: Vector3) -> Callable:
		return func():
			ma.day_time = 0.45
			ma._pose(wo, hin, 0.0)
			los_fx(art, 1, ma._flat(hin), nr)
			ev.ph = ph
			await ma.get_tree().create_timer(warte).timeout
	var lp := Vector3(-27, 0.3, 267)
	ma.shot_posen.append(["waschtour_mantel", func():
		await los_.call("mantel", 0, 0, 0.2, lp, lp + Vector3(-6, 0, 0)).call()
		er().global_position = ma._flat(lp + Vector3(-5.0, 0, 0))
		_phase(1)
		er().sagen(tr("GUTEN TAG. ICH BIN EIN MENSCH. EINEN FISCH BITTE."), 30.0)
		await ma.get_tree().create_timer(1.5).timeout])
	for i in 3:
		ma.shot_posen.append(["ronny_%d" % i, func():      # Update 219: er allein, von nah
			await los_.call("mantel", 0, 0, 0.1, lp, lp + Vector3(-6, 0, 0)).call()
			aus_fx()
			haus().nimm("tour")
			er().anziehen([FIGUR.RONNY, FIGUR.RONNY.merged({"hut": 3, "ta": 1, "ja": 0}, true), FIGUR.RONNY.merged({"ob": 2, "ja": 3, "ta": 2, "ho": 4}, true)][i])
			er().global_position = ma._flat(lp + Vector3(-2.6, 0, 0))
			er().rotation.y = -PI / 2 + PI + [0.25, -0.5, 2.6][i]
			await ma.get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["waschtour_klau", func():
		await los_.call("klau", 1, 0, 0.1, lp, lp + Vector3(-6, 0, 0)).call()
		er().global_position = ma._flat(lp + Vector3(-1.2, 0, 0))
		await ma.get_tree().create_timer(1.6).timeout])
	ma.shot_posen.append(["waschtour_bass", func():
		await los_.call("bass", 0, 0, 0.1, lp, lp + Vector3(-4, 0, 0)).call()
		er().global_position = ma._flat(lp + Vector3(-4, 0, 0))
		await ma.get_tree().create_timer(2.0).timeout])
	ma.shot_posen.append(["waschtour_laster", func():
		var ln: Node3D = ma.laster.node
		los_fx("laster", 1, ln.position, 0)
		steuer_fx(1)
		ev.pt = -60.0
		ma._pose(ln.global_transform * Vector3(-3.4, 0.3, -7.5), ln.global_transform * Vector3(0, 1.6, -2.0), 0.0)
		await ma.get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["waschtour_buehne", func():
		aus_fx()
		var r: Node3D = ma.dorf.ronny
		ma._pose(r.global_transform * Vector3(-1.6, 0.2, -2.6), r.global_transform * Vector3(0, 1.3, 0), 0.0)
		haus().nimm("")
		await ma.get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["waschtour_pappe", func():
		haus().nimm("tour")
		await ma.get_tree().create_timer(0.8).timeout
		haus().nimm("")])
	ma.shot_posen.append(["waschtour_opa", func():
		var o: Node3D = ma.dorf.opa
		ma._pose(o.global_transform * Vector3(1.4, 0.2, -4.2), o.global_position, 0.0)
		los_fx("aerger", 1, o.global_position, 1)
		er().global_position = ma._flat(o.global_transform * Vector3(1.1, 0, 1.4))
		await ma.get_tree().create_timer(2.2).timeout])
	ma.shot_posen.append(["waschtour_hilfe", func():
		aus_fx()
		var b := -1
		for i in ma.t_size.size():
			if ma.t_size[i] == 1 and ma.t_zone[i] == 1:
				b = i
				break
		var q: Vector3 = ma.tree_pos(b)
		ma._pose(q + Vector3(3.2, 0.3, 3.2), q, 0.0)
		los_fx("hilfe", 1, q, b)
		er().global_position = q + Vector3(2.0, 0, -1.0)
		await ma.get_tree().create_timer(2.5).timeout])
