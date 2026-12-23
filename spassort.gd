extends Node
## Update 169 "Spaß zusammen": Grundlage für karaoke.gd, bowling.gd, teamtag.gd, auftrag.gd und tauziehen.gd (alle hängen an funktionen.gd).
## - Die fünf Sachen kommen nacheinander, nie zwei auf einmal: REIHE = [Modul, ab Zone, Satz zum ersten Mal]. Der Host zählt in prog.spass169 {n, t}.
## - Läuft gerade ein Spiel mit einer Taste (taste() != ""), gehen [E], Linksklick und der große Handy-Knopf nur dorthin (interact.gd, touch.gd, player.gd).

const FIG := preload("res://figuren.gd")
const LP := preload("res://lagerplan.gd")
const GLB := "spass169"
const REIHE := [
	["karaoke", 3, "Am Lagerfeuer steht jetzt ein Mikrofon. Sing mit der Band, die Frösche geben Noten!"],
	["bowling", 4, "Im Viertel Spaß & Feierabend gibt es jetzt eine Bowlingbahn mit Fässern."],
	["teamtag", 5, "An der Nordstraße stehen zwei leere Holzgestelle, ein blaues und ein rotes. Wer stapelt schöner?"],
	["auftrag", 6, "Am Platz hängt ein roter Kasten mit geheimen Aufträgen. Psst!"],
	["tauziehen", 7, "Am Angelteich liegt ein dickes Tau. Die Affen warten schon auf der anderen Seite."],
]
## Update 170 Band: eigene Reihe, wechselt sich mit REIHE ab (prog.spass169.b), derselbe Abstand von 20 Minuten
const BAND := [
	["konzert", 3, "Am Konzert-Bogen hängt ein Plakat. Ihr dürft ein großes Konzert geben!"],
	["bandsuche", 4, "Fritz sucht neue Leute für die Band. Am Konzert-Bogen hängt ein Zettel, wo sie wohnen."],
	["klangholz", 5, "An der Nordstraße steht jetzt eine Klangwerkstatt. Dort wird aus Holz Musik."],
	["bandtour", 6, "An der Südstraße steht jetzt ein bunter Bandwagen. Die Band will auf Tour gehen!"],
]
const PAUSE_S := 1200.0         # mindestens 20 Minuten Spielzeit zwischen zwei neuen Sachen
const PAUSE_ERST := 240.0       # wer schon weit ist, bekommt die erste nach vier Minuten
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
	return alle or int(main.prog.get("spass169", {}).get("n", 0)) > nr


## Jeden Frame: true, wenn der Ort steht. Er bleibt unter dem Boden, bis er dran ist
func ort_da() -> bool:
	if node == null or not main.in_game or main.prog.is_empty():
		return false
	if nr == 0 and multiplayer.is_server():
		_reihum(get_process_delta_time())
	if node.visible:
		return true
	if offen():
		fk.setzen(self, 3.0)
		if node.visible and main.baustellen:
			main.baustellen._wiese()  # jetzt liegt hier auch Kies
	return node.visible


func _reihum(delta: float) -> void:
	var d: Dictionary = main.prog.get_or_add("spass169", {"n": 0, "t": 0.0})
	var n := int(d.n)
	var b := int(d.get("b", 0))
	d.t = float(d.t) + delta
	if float(d.t) < (PAUSE_ERST if n == 0 and main.unlocked_zone >= 6 else PAUSE_S):
		return
	var z := reihum_naechstes(n, b, main.unlocked_zone)
	if z.is_empty():
		return
	d[z[0]] = int(d.get(z[0], 0)) + 1
	d.t = 0.0
	main._send_team(0, z[1])
	main.sync_prog.rpc(main.prog)


## Was kommt als Nächstes dazu? [Zähler, Satz] oder []. Die Band ist dran, sobald sie hinter der anderen Reihe liegt
static func reihum_naechstes(n: int, b: int, zone: int) -> Array:
	var geht_n := n < REIHE.size() and zone >= int(REIHE[n][1])
	var geht_b := b < BAND.size() and n > 0 and zone >= int(BAND[b][1])
	if geht_b and (b < n or not geht_n):
		return ["b", BAND[b][2]]
	return ["n", REIHE[n][2]] if geht_n else []


func band_offen(i: int) -> bool:
	return alle or int(main.prog.get("spass169", {}).get("b", 0)) > i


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
		schau.draw.connect(func(): malen(schau, schau.size))
		main.ui_root.add_child(schau)
	schau.visible = an and main.overlay_kind == ""
	if schau.visible:
		var w := minf(breit, main.ui_root.size.x - (620.0 if main.mobile else 40.0))
		schau.offset_left = -w * 0.5
		schau.offset_right = w * 0.5
		schau.offset_top = -hoch - 118.0
		schau.offset_bottom = -118.0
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
