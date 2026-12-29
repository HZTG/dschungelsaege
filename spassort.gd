extends Node
## Update 169 "Spaß zusammen": Grundlage für karaoke.gd, bowling.gd, teamtag.gd, auftrag.gd und tauziehen.gd (alle hängen an funktionen.gd).
## - Alle Sachen kommen nacheinander, nie zwei auf einmal: REIHE = [Modul, ab Zone, Satz zum ersten Mal]. Die mit der kleinsten Zone zuerst.
##   Der Host merkt sich in prog.spass169 {da: [Module], t}, was schon da ist. Neue Zeilen darf man überall einfügen.
## - Läuft gerade ein Spiel mit einer Taste (taste() != ""), gehen [E], Linksklick und der große Handy-Knopf nur dorthin (interact.gd, touch.gd, player.gd).

const FIG := preload("res://figuren.gd")
const LP := preload("res://lagerplan.gd")
const GLB := "spass169"
const REIHE := [
	["karaoke", 3, "Am Lagerfeuer steht jetzt ein Mikrofon. Sing mit der Band, die Frösche geben Noten!"],
	["bowling", 4, "Im Viertel Spaß & Feierabend gibt es jetzt eine Bowlingbahn mit Fässern."],
	["teamtag", 5, "Im Camp stehen zwei leere Holzgestelle, ein blaues und ein rotes. Wer stapelt schöner?"],
	["auftrag", 6, "Am Platz hängt ein roter Kasten mit geheimen Aufträgen. Psst!"],
	["tauziehen", 7, "Am Angelteich liegt ein dickes Tau. Die Affen warten schon auf der anderen Seite."],
	["fotowett", 8, "An einem Tor vom Camp hängt jetzt ein Bilderrahmen. Wer macht das beste Foto der Woche?"],  # Update 168
	["flagge", 9, "Am Fahnenmast stehen Farben. Dort könnt ihr eure eigene Flagge malen."],
	["kuerbisball", 10, "Beim Camp ist jetzt ein kleiner Fußballplatz. Gespielt wird mit einem Kürbis!"],
	# Update 168 Einfälle (einfallort.gd)
	["schwein", 2, "Im Wald schnüffelt ein Schweinchen herum. Wo es stehen bleibt, lohnt sich Graben."],
	["witzbaum", 3, "Im Wald steht ein Baum mit roter Fliege. Er sagt, er kennt Witze. Folge den Pfeilen am Boden!"],
	["notizbuch", 3, "Opa hat euch sein Notizbuch geschenkt. Mit [J] schlägst du es auf, da steht alles drin."],
	["ruhebank", 4, "Am Angelteich steht jetzt eine Bank für ruhige Abende. Schnitz etwas oder lass Steine hüpfen."],
	["flasche", 5, "Im Wald fließt ein Bach bis zum Meer. Daneben liegen leere Flaschen und Papier. Folge den Pfeilen am Boden!"],
	["spiegelteich", 6, "Im Wald liegt ein Teich, der ein bisschen zu weit in die Zukunft schaut. Folge den Pfeilen am Boden!"],
	["entdeckerwand", 3, "Im Westen vom Camp steht jetzt die Entdecker-Wand. Dort hängt ein Bild von allem, was ihr schon gefunden habt!"],  # Runde 196
	["drachen", 6, "Oben auf dem Aussichtsturm hängt jetzt ein Drachen. Mal ihn an und lass ihn steigen!"],
]
## Neue Zeilen immer hinten anfügen, band_offen() zählt die Zeilen.
## Update 172 Band: kommt in derselben Reihe wie REIHE, was zur kleinsten Zone gehört zuerst
const BAND := [
	["konzert", 3, "Am Konzert-Bogen hängt ein Plakat. Ihr dürft ein großes Konzert geben!"],
	["bandsuche", 4, "Fritz sucht neue Leute für die Band. Am Konzert-Bogen hängt ein Zettel, wo sie wohnen."],
	["klangholz", 5, "Im Camp steht jetzt eine Klangwerkstatt. Dort wird aus Holz Musik."],
	["bandtour", 6, "Im Camp steht jetzt ein bunter Bandwagen. Die Band will auf Tour gehen!"],
	# Update 198
	["wanderstempel", 5, "An euren geheimen Orten wohnt jetzt die Maus Mila. Geht noch einmal hin, sie hat einen Stempel für euch!"],
	["trudeband", 11, "Schildkröte Trude mag eure Musik. Auf der nächsten Tour trägt sie der Band die schweren Sachen!"],
	["waldlieder", 4, "Eure Lieder aus dem Wald stecken jetzt in einem Köcher am Rücken. Bringt die Noten zur Bühne, dann lernt die Band sie!"],
	["buehne", 8, "Fritz hat einen Plan: Für eure Band-Sterne baut er die Bühne aus. Jeder neue Stern zählt!"],
	["wunschabend", 5, "An manchen Abenden kommen jetzt Gäste an die Bühne und wünschen sich Lieder. Spielt sie, sie bringen seltene Geschenke mit!"],  # Runde 204
	["inselkonzert", 5, "Im Camp steht jetzt eine große Tafel mit eurer Insel. Sie zeigt den Weg zum größten Konzert, das es je gab!"],  # Runde 215
]
const PAUSE_S := 1200.0         # mindestens 20 Minuten Spielzeit zwischen zwei neuen Sachen
const PAUSE_ERST := 240.0       # wer schon weit ist, bekommt die erste nach vier Minuten
const PAUSE_ANDERE := 420.0     # so viel Abstand zur anderen Reihe (neuort.gd)
static var alle: bool = Array(OS.get_cmdline_user_args()).any(func(a): return a in ["--u109check", "--orte7", "--interakt"] or a.begins_with("--spass="))

var main: Node
var fk: Node
var node: Node3D
var headless := DisplayServer.get_name() == "headless"
var nr := 0                     # Nummer in REIHE
var ab: int = 3
var schau: Control              # eigene Anzeige unten in der Mitte


func _init_ort(i: int) -> void:
	nr = i
	ab = REIHE[i][1]


func offen() -> bool:
	return alle or REIHE[nr][0] in main.prog.get("spass169", {}).get("da", [])


## Kann es überhaupt schon kommen? (zum Beispiel: steht der Turm?)
func bereit() -> bool:
	return true


## Jeden Frame: true, wenn der Ort steht. Er bleibt unter dem Boden, bis er dran ist
func ort_da() -> bool:
	if node == null or not main.in_game or main.prog.is_empty():
		return false
	if self == fk.karaoke and multiplayer.is_server():  # Update 178: nur einer zählt (die Band-Module haben auch nr 0)
		_reihum(get_process_delta_time())
	if node.visible:
		return true
	if offen():
		fk.setzen(self, 3.0)
	return node.visible


func _reihum(delta: float) -> void:
	var d: Dictionary = main.prog.get_or_add("spass169", {"da": [], "t": 0.0})
	var da: Array = d.get_or_add("da", [])
	d.t = float(d.get("t", 0.0)) + delta
	if float(main.prog.get("r170", {}).get("t", INF)) < PAUSE_ANDERE:  # gerade kam etwas aus neuort.gd
		return
	if float(d.t) < (PAUSE_ERST if da.is_empty() and main.unlocked_zone >= 6 else PAUSE_S):
		return
	var wahl: Array = []
	for r in REIHE + BAND:
		if not r[0] in da and main.unlocked_zone >= int(r[1]) and (wahl.is_empty() or int(r[1]) < int(wahl[1])) and fk.get(r[0]).bereit():
			wahl = r
	if wahl.is_empty():
		return
	da.append(wahl[0])
	d.t = 0.0
	main._send_team(0, wahl[2])
	fk.wegvogel.zu_ort.rpc(wahl[0])
	main.sync_prog.rpc(main.prog)


func band_offen(i: int) -> bool:
	return alle or BAND[i][0] in main.prog.get("spass169", {}).get("da", [])


# ---------------------------------------------------------------- Eine Taste für alles

## Aufschrift für den großen Knopf, solange [E] und Linksklick zum Spiel gehören ("" = gerade nicht)
func taste() -> String:
	return ""


func druck(_an: bool) -> void:
	pass


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey or ev is InputEventMouseButton or ev is InputEventAction or ev is InputEventJoypadButton) or ev.is_echo():
		return
	if (ev.is_action("interact") or ev.is_action("chop")) and taste() != "" and main.overlay_kind == "":
		get_viewport().set_input_as_handled()
		druck(ev.is_pressed())


# ---------------------------------------------------------------- Helfer

func ich_id() -> int:
	return main._my_id()


func spieler_nah(peer: int, r: float) -> bool:
	return fk.steht_bei(peer, node, r)


func wo(p: Vector3) -> Vector3:
	return node.global_transform * p


## Sätze über einem Kopf, nach s Sekunden wieder weg
func sagt(f: Dictionary, h: float, text: String, s := 2.6) -> void:
	if headless:
		return
	if not f.has("blase"):
		f["blase"] = fk.blase(f.n, h)
	var b: Label3D = f.blase
	b.text = text
	b.visible = true
	var nr_: int = int(b.get_meta("nr", 0)) + 1
	b.set_meta("nr", nr_)
	get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(b) and int(b.get_meta("nr")) == nr_:
			b.visible = false)


func weg(fs: Array) -> void:
	for f in fs:
		main.chips((f.n as Node3D).global_position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 8)
		f.n.queue_free()
	fs.clear()


## Anzeige unten in der Mitte (malen() zeichnet sie), breit x hoch
func schau_zeigen(an: bool, breit := 900.0, hoch := 220.0) -> void:
	if headless:
		return
	if schau == null:
		if not an:
			return
		schau = Control.new()
		schau.mouse_filter = Control.MOUSE_FILTER_IGNORE
		schau.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		schau.add_to_group("schau")
		schau.draw.connect(func(): malen(schau, schau.size))
		main.ui_root.add_child(schau)
	schau.visible = an and main.overlay_kind == ""
	if schau.visible:
		var w := minf(breit, main.ui_root.size.x - (620.0 if main.mobile else 40.0))
		schau.offset_left = -w * 0.5
		schau.offset_right = w * 0.5
		var tief := -14.0 if main.mobile and main.funktionen.spiel() != null or main.funktionen.viersaiten.wer == self else -118.0  # Update 200: spielt man selbst, ist die Leiste am Handy weg (touch.gd) und die Figur bleibt frei
		if main.mobile and main.funktionen.viersaiten.wer == self:   # Runde 215: unten liegen die vier Felder für die Daumen, oben ist dann alles frei
			w = minf(breit, main.ui_root.size.x - 250.0)
			schau.offset_left = -w * 0.5
			schau.offset_right = w * 0.5
			tief = hoch + 14.0 - main.ui_root.size.y
		schau.offset_top = -hoch + tief
		schau.offset_bottom = tief
		schau.queue_redraw()


func malen(_c: Control, _g: Vector2) -> void:
	pass


func brett(c: Control, r: Rect2) -> void:
	c.draw_style_box(main.guistil.schild(Color(0.15, 0.09, 0.05, 0.88), Color(0.52, 0.34, 0.17), 14, 4), r)


func schrift(c: Control, t: String, p: Vector2, gr: int, f: Color, breit := -1.0, wie := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string_outline(main.font_bold, p, t, wie, breit, gr, 6, Color(0.1, 0.05, 0.02, f.a))
	c.draw_string(main.font_bold, p, t, wie, breit, gr, f)


# ---------------------------------------------------------------- Vorgaben für funktionen.gd

func bauen() -> void:
	pass


func target(_p: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func fill() -> void:
	pass


func selbsttest() -> Array:
	return []


func innen_check() -> Array:
	return []


func posen() -> void:
	pass
