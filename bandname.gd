extends "res://spassort.gd"
## Runde 219: die Band bekommt einen eigenen Namen, einen je Spielstand (main.prog.bandname, leer = "Fritz' Dschungel-Band").
## Er steht am Bogen der Bühne, auf dem Bandwagen, auf der Konzert-Tafel und auf dem Banner, das das Publikum hochhält. Eintragen kann ihn jeder
## im Fenster der Band, der Host prüft.

const LANG := 24
const ALT := "Fritz' Dschungel-Band"
const IDEEN := ["Die Rostigen Rüben", "Affen ohne Noten", "Die Nassen Socken", "Schwein gehabt", "Harz und Schmerz", "Die Lauten Lurche", "Holz vor der Hütte", "Pinguin im Ofen",
	"Die Drei Fragezwerge", "Sägewerk Süd", "Kokosnuss kaputt", "Die Müden Biber", "Donnerdackel", "Käse mit Bass", "Oma ist lauter", "Die Fünf Faultiere", "Banane quer", "Kettensalat"]

var schilder: Array = []        # [Label3D, Größe, breit]
var steht := ""
var acc := 0.0
var feld: LineEdit


## So heißt die Band, fertig zum Anzeigen
func titel() -> String:
	var t := str(main.prog.get("bandname", ""))
	return main.SPRACHE.verdecken(t) if t != "" else tr(ALT)


static func sauber(t: String) -> String:
	var out := ""
	for c in t.strip_edges():
		if c.unicode_at(0) >= 32 and not c in ["[", "]", "%"]:
			out += c
	return out.left(LANG).strip_edges()


@rpc("any_peer", "call_local", "reliable")
func req_name(t: String) -> void:
	if multiplayer.is_server():
		nennen(main._sender(), t)


func nennen(s: int, t: String) -> bool:
	if main._player(s) == null or t.length() > 200:
		return false
	t = sauber(t)
	if t == str(main.prog.get("bandname", "")):
		return false
	main.prog["bandname"] = t
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat der Band einen Namen gegeben: %s" % [main._pname(s), t] if t != "" else "%s hat der Band ihren alten Namen zurückgegeben." % main._pname(s))
	fest.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func fest() -> void:
	if headless or main.dorf == null or main.dorf.anker == null:
		return
	main.play_sfx("fanfare", main.drum_p, -6.0)
	main.confetti_at(main.dorf.anker_xf() * Vector3(7.6, 3.6, 0))


## Ein Schild, auf dem immer der Name der Band steht. breit: so viele Meter passen drauf
func schild(l: Label3D, breit: float) -> void:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	schilder.append([l, l.font_size, breit])
	steht = ""


func _process(delta: float) -> void:
	if main == null or headless or not main.in_game or main.prog.is_empty():
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.5
	var t := titel()
	if t == steht:
		return
	steht = t
	schilder = schilder.filter(func(e): return is_instance_valid(e[0]))
	for e in schilder:
		var l: Label3D = e[0]
		l.text = t
		var b: float = main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, e[1]).x * l.pixel_size
		l.font_size = int(e[1] * clampf(float(e[2]) * 0.86 / maxf(0.1, b), 0.3, 1.5))


# ---------------------------------------------------------------- Kachel im Fenster der Band (bandheld._fill_platz)

func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var los := func(t: String):
		req_name.rpc_id(1, t)
		get_tree().create_timer(0.25).timeout.connect(func():
			if main.overlay_kind == "fk_" + str(fk.bandheld.name):
				main._fill_overlay())
	var k: PanelContainer = g.kachel(o, "f_stern", g.GOLD, tr("Eure Band heißt: %s") % g.roh(titel()), "Der Name steht an der Bühne, auf dem Bandwagen und auf dem Banner im Publikum.",
		[["Überrasch mich", true, func(): feld.text = tr(IDEEN.filter(func(x): return tr(x) != feld.text).pick_random())], ["So heißen wir", true, func(): los.call(feld.text)]])
	feld = LineEdit.new()
	feld.placeholder_text = "Name für die Band"
	feld.text = str(main.prog.get("bandname", ""))
	feld.max_length = LANG
	feld.text_submitted.connect(los)
	g.spalte(k).add_child(feld)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("bandname")
	var ich: int = main._my_id()
	if sauber("  [b]Zu lang für ein kleines Schild%s an der Bühne  ").length() > LANG or "[" in sauber("[b]A") or sauber("   ") != "":
		f.append("bandname: Text wird nicht geputzt")
	for t in IDEEN:
		if t.length() > LANG or tr(t).length() > LANG:
			f.append("bandname: Vorschlag zu lang: %s" % t)
	main.prog["bandname"] = ""
	if titel() != tr(ALT) or not nennen(ich, "Donnerdackel") or titel() != "Donnerdackel" or nennen(ich, "Donnerdackel") or nennen(987654, "X"):
		f.append("bandname: Name kommt nicht an (%s)" % titel())
	if alt == null:
		main.prog.erase("bandname")
	else:
		main.prog["bandname"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["bn_buehne", func():
		main.prog["bandname"] = "Donnerdackel"
		await fk.bandheld._szene(3, 15200.0)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["bn_fenster", func():
		fk.bandheld.weg(main._my_id())
		await get_tree().create_timer(0.8).timeout
		fk.bandheld.fenster = "platz"
		await fk.zeig_fenster(fk.bandheld, main.dorf.spot_pos())])
