extends "res://waldklein.gd"
## Update 214 "Verlorene Stiefel": in jeder der 25 Zonen steckt irgendwo neben einem Weg ein einzelner Stiefel mit einem Zettel darin. Jeder
## erzählt sein Stück der Geschichte (Tilda Tausendfuß und der Fremde vom Waldball), in der Reihenfolge der Zonen. In Zone 1 wartet Tilda und
## zieht sie wieder an (fern_tilda.gd), mit allen 25 geht die Geschichte auf.
## Host entscheidet. Daten: main.prog.stiefel214 [Zonen], 99 = das Ende ist gespielt. Gilt für die ganze Welt, nicht nur für eine Runde.

const GLB_ORT := "res://models/waldorte214.glb"
const ENDE := 99
const TEILE := [
	"Ich bin Stiefel Nummer eins, vorne links. Gestern war Waldball! Tilda hat 26 Füße und 26 Stiefel. Also, hatte. Beim ersten Walzer bin ich davongeflogen.",
	"Nummer zwei hier. Ein Fremder bat Tilda zum Tanz. Er war klein, höflich und sehr nervös. Sein Gesicht sah man nicht, der Hut ging ihm bis zum Kinn.",
	"Nummer drei. Der Fremde konnte tanzen! Er ist Tilda kein einziges Mal auf die Füße getreten. Bei 26 Füßen ist das ein Weltrekord.",
	"Nummer vier. Die Kapelle spielte schneller. Tilda drehte sich, ich drehte mich mit, und dann drehte ich mich allein weiter. Bis in diesen Wald.",
	"Nummer fünf. \"Wie heißt du?\", fragte Tilda. \"Das sage ich nach dem nächsten Tanz\", sagte der Fremde. Es wurde ein sehr langer nächster Tanz.",
	"Nummer sechs. Sie tanzten aus dem Saal hinaus und einfach weiter, quer über die Insel. Der Geiger lief hinterher. Er hat heute noch Muskelkater.",
	"Nummer sieben. Hier war es so finster, dass Tilda eine Weile mit einem Busch getanzt hat. Der Busch fand es schön.",
	"Nummer acht. Tilda schenkte dem Fremden eine Blume. Er wurde rot. Und zwar überall, von oben bis unten. Ganz schön viel Rot für jemanden, der fast nur aus Hals besteht.",
	"Nummer neun. Pause! Es gab Saft. Tilda trank einen Becher. Der Fremde aß lieber die Erde aus dem Blumentopf. \"Lecker\", sagte er. Da hätte man schon etwas merken können.",
	"Nummer zehn. Beim Tango durch den Schlamm blieb ich stecken. Der Fremde nicht. Er sagte, Schlamm erinnere ihn an zu Hause.",
	"Nummer elf. Tilda verhedderte sich in einer Liane, mit elf Beinen gleichzeitig. Der Fremde fädelte sie wieder aus. Er ist unglaublich gelenkig.",
	"Nummer zwölf. \"Kalte Füße?\", fragte Tilda. \"Kenne ich nicht\", sagte der Fremde. Schon wieder so ein Hinweis! Aber auf Stiefel hört ja keiner.",
	"Nummer dreizehn. Ich bin der Unglücksstiefel. Auf mir ist Tilda ausgerutscht und hat dabei einen neuen Modetanz erfunden: den Rutsch.",
	"Nummer vierzehn. Ein Affe wollte mittanzen. Er hat mich als Mütze getragen und dann hier vergessen. Seitdem rieche ich nach Banane.",
	"Nummer fünfzehn. \"Du hast ja gar keine Schuhe an\", sagte Tilda zum Fremden. \"Äh\", sagte der Fremde. \"Schau mal, ein Vogel!\"",
	"Nummer sechzehn. Es war wirklich ein Vogel. Ein großer. Er schaute den Fremden sehr hungrig an. Da stampfte Tilda mit allen Füßen, und er flog weg. Ich leider auch.",
	"Nummer siebzehn. \"Du hast mich gerettet\", sagte der Fremde. \"Ach was\", sagte Tilda. \"Ich habe nur den Takt gehalten.\" Dann schauten beide sehr lange auf den Boden.",
	"Nummer achtzehn. Es fing an zu regnen. Tilda suchte ein Dach. Der Fremde kam erst richtig in Schwung. Regen, sagte er, sei sein Lieblingswetter.",
	"Nummer neunzehn. Unter einem großen Blatt zählte Tilda ihre Stiefel. Noch acht. Sie zählte lieber noch einmal. Noch sieben. Das war dann ich.",
	"Nummer zwanzig. \"Was versteckst du unter deinem Hut?\", fragte Tilda. \"Das sage ich nach fünf Tänzen\", sagte der Fremde. Es klang, als hätte er Angst davor.",
	"Nummer einundzwanzig. Jetzt tanzten sie ganz langsam. Ich bin nicht davongeflogen. Ich bin einfach eingeschlafen und liegen geblieben.",
	"Nummer zweiundzwanzig. \"Weißt du\", sagte Tilda, \"mir ist ganz egal, wie viele Füße jemand hat.\" Der Fremde stolperte. Worüber, hat keiner verstanden.",
	"Nummer dreiundzwanzig. Von weit her schlug es Mitternacht. \"Oh nein!\", rief der Fremde. \"Ich muss unter die Erde! Ich meine, nach Hause!\"",
	"Nummer vierundzwanzig. Tilda rannte ihm nach, so schnell zwei Dutzend nackte Füße können. Aber da war nur noch ein kleines Loch im Boden. Und er war weg.",
	"Nummer fünfundzwanzig. Zwei Stiefel hatte Tilda noch. Ich fiel ihr vor Kummer vom Fuß. Den allerletzten stellte sie neben das Loch, falls dort jemand einziehen möchte. Bringt uns alle zu ihr, dann seht ihr, ob jemand eingezogen ist!"]
const SCHLUSS := "Jemand ist eingezogen: Egon, der Regenwurm. Er hat keinen einzigen Fuß. Darum ist er auch auf keinen draufgetreten. \"Ich dachte, ohne Füße darf man nicht zum Ball\", sagte er. \"Ich habe 26\", sagte Tilda. \"Das reicht locker für uns beide.\" Und seitdem tanzen sie. Ende."

var seite := 0                # aufgeschlagen im Fenster, 0 bis 25


func _init() -> void:
	arten = ["stiefel"]


func da_zonen() -> Array:
	return main.prog.get("stiefel214", []).map(func(z): return int(z))


func zahl() -> int:
	return da_zonen().filter(func(z): return z != ENDE).size()


func weg_da(k: Vector2i) -> bool:
	return main.zone_at(Vector3(k.x, 0, k.y)) in da_zonen()


func stiefel(z: int, eltern: Node3D, pos: Vector3, gr := 1.0) -> MeshInstance3D:
	return _teil("TStiefel%d" % ((z - 1) % 5), eltern, pos, gr)


func _teil(mesh: String, eltern: Node3D, pos: Vector3, gr: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB_ORT, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = SICHT
	eltern.add_child(mi)
	return mi


func aufbau(_k: Vector2i, d: Dictionary) -> void:
	d.t = randf() * 5.0
	d.g = gelenk(Vector3.ZERO, d.n)
	stiefel(d.z, d.g, Vector3.ZERO, 1.7)
	d.zettel = _teil("TZettel", d.g, Vector3(0.03, 1.0, 0.03), 1.15)
	d.zettel.rotation = Vector3(-0.2, 0.25, 0.12)
	saeule(d.n, 0.3, 0.8)


## Er hüpft ungeduldig auf der Stelle, zweimal, dann ist wieder Ruhe. So findet man ihn auch mit den Ohren
func bewegen(_k: Vector2i, d: Dictionary, delta: float) -> void:
	d.t += delta
	var t: float = fposmod(d.t, 5.0)
	var hoch: float = absf(sin(t * PI * 2.0)) if t < 1.0 else 0.0
	d.g.position.y = 0.32 * hoch
	d.g.rotation.z = 0.16 * sin(t * PI * 2.0) if t < 1.0 else 0.0
	d.zettel.rotation.z = 0.12 + 0.05 * sin(d.t * 2.0)
	var n := 0 if t < 0.5 else 1 if t < 1.0 else 2
	if n != d.get("n_", 2):
		d["n_"] = n
		if n > 0:
			ton("klopf", d, -5.0, 0.8 + 0.15 * n)


func target(p: Vector3) -> Array:
	for k in da:
		var d: Dictionary = da[k]
		if main._flat(p).distance_squared_to(d.o[0]) < 14.0 and fk.schaut(d.o[0] + Vector3(0, 0.6, 0), 3.4, 0.82):
			return ["stiefel", k]
	return []


func prompt(_t: Array) -> String:
	return "[E] Den Stiefel mitnehmen und den Zettel lesen"


func use(t: Array) -> void:
	will(t[1])


func tat(s: int, k: Vector2i, _i: int) -> void:
	var z: int = main.zone_at(Vector3(k.x, 0, k.y))
	if z in da_zonen():
		return
	var l: Array = da_zonen() + [z]
	main.prog["stiefel214"] = l
	gefunden.rpc(l, k, s)
	fk.erfahrung.geben(s, "fund")
	main._give(s, "harz", 2)
	if zahl() == TEILE.size():
		main._send_team(0, "Das war der letzte Stiefel! Alle 25 sind da. Bringt sie Tilda in Zone 1!")
	else:
		main._send_team(0, "%s hat einen von Tildas Stiefeln gefunden! Jetzt sind es %d von 25." % [main._pname(s), zahl()])


@rpc("authority", "call_local", "reliable")
func gefunden(l: Array, k: Vector2i, s: int) -> void:
	main.prog["stiefel214"] = l
	var z: int = main.zone_at(Vector3(k.x, 0, k.y))
	if headless:
		return
	if da.has(k):
		var d: Dictionary = da[k]
		var g: Node3D = d.g
		var p = main._player(s)
		g.reparent(main)
		var von := g.global_position
		var tw := g.create_tween()
		tw.tween_method(func(t: float):
			var nach: Vector3 = p.global_position + Vector3(0, 0.7, 0) if is_instance_valid(p) else von
			g.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 1.3, 0)
			g.rotation.y = t * 12.0
			g.scale = Vector3.ONE * (1.0 - 0.7 * t), 0.0, 1.0, 0.7)
		tw.tween_callback(g.queue_free)
		main.play_sfx("boing", von, 0.0, 1.3)
		main.play_sfx("funkeln", von, -2.0)
		main.chips(von + Vector3(0, 0.5, 0), Color(1, 0.8, 0.25), 14)
		abbau(k)
	if s == main._my_id():
		get_tree().create_timer(0.8).timeout.connect(func():
			if main.in_game and main.overlay_kind == "":
				lesen(z - 1))


# ---------------------------------------------------------------- Fenster

func lesen(i: int) -> void:
	seite = clampi(i, 0, TEILE.size())
	fk.oeffnen(self, main.local_player.global_position)


func fill() -> void:
	var g: Node = main.guistil
	var hat := da_zonen()
	main.overlay_title.text = "TILDAS STIEFEL"
	var body: VBoxContainer = main.overlay_body
	var v: VBoxContainer = g.blatt(body, "card_max")
	if seite == TEILE.size():
		g.absatz(v, "[b]%s[/b]" % tr("Das Ende"), 22)
		g.absatz(v, tr(SCHLUSS), 20)
	else:
		g.absatz(v, "[b]%s[/b]" % (tr("Stiefel %d von 25") % (seite + 1)), 22)
		g.absatz(v, tr(TEILE[seite]) if seite + 1 in hat else tr("Dieser Stiefel fehlt noch. Er steckt irgendwo in Zone %d, nicht weit von einem Weg. Man hört ihn hüpfen.") % (seite + 1), 20)
	g.hinweis(body, tr("Gefunden: %d von 25") % zahl())
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(r)
	g.knopf(r, "Zurückblättern", seite > 0, _blatt.bind(seite - 1))
	g.knopf(r, "Weiterblättern", seite < TEILE.size() - (0 if ENDE in hat else 1), _blatt.bind(seite + 1))


func _blatt(i: int) -> void:
	seite = i
	main._fill_overlay()


func selbsttest() -> Array:
	var f := []
	var hatte = main.prog.get("stiefel214")
	main.prog["stiefel214"] = []
	if TEILE.size() != 25 or main.MAX_ZONE != 25:
		f.append("stiefel: %d Teile" % TEILE.size())
	for z in range(1, 26):
		var l: Dictionary = fk.waldplatz.liste(z, "stiefel")
		if l.size() != 1:
			f.append("stiefel: Zone %d hat %d" % [z, l.size()])
			continue
		var k: Vector2i = l.keys()[0]
		var d := probe_an(k, z, "stiefel")
		bewegen(k, d, 0.1)
		tat(1, k, 0)
		tat(1, k, 0)
		if zahl() != z or not weg_da(k):
			f.append("stiefel: nach Zone %d sind es %d" % [z, zahl()])
	if zahl() != 25:
		f.append("stiefel: nur %d" % zahl())
	aufraeumen()
	main.prog.erase("stiefel214")
	if hatte != null:
		main.prog["stiefel214"] = hatte
	return f


func posen() -> void:
	for z in [2, 5, 9]:
		for k in fk.waldplatz.liste(z, "stiefel"):
			pose("stiefel_%d" % z, k, z, "stiefel", 0.45, func(_k, d): d.t = 0.0, 0.25, 2.8)
	main.shot_posen.append(["stiefel_fenster", func():
		main.prog["stiefel214"] = [1, 2, 3]
		seite = 2
		fk.zeig_fenster(self, main.local_player.global_position)
		await get_tree().create_timer(0.8).timeout])
