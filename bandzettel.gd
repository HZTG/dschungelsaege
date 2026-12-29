extends "res://spassort.gd"
## Runde 219: Liedwünsche auf Zetteln. Zwischen zwei Liedern wirft das Publikum Zettel nach vorn, sie klatschen dir ins Bild. Auf dem einen steht meistens
## Unsinn, auf dem zweiten ein Lied. Wer auf "Spielen wir!" drückt, erfüllt den Wunsch: klappt das Lied, liegt ein Viertel mehr im Hut, und nach jedem
## dritten Wunsch schenkt ein Tier etwas. Der Pinguin sucht außerdem sein Fahrrad, das ist eine längere Geschichte.
## Der Host sucht aus. Gemerkt: main.prog.bandzettel {n: erfüllte Wünsche, rad: so weit ist die Sache mit dem Fahrrad}

const BK := preload("res://baukasten.gd")
const OFT := 0.7
const ERST_S := 1.4
const JE_S := 3.4               # so lange klebt ein Zettel, bevor der nächste kommt
const MEHR := 1.25
const GUT := 0.6
const GESCHENK_JE := 3
const GABEN := ["banane", "kokos", "honig", "melone"]
const WER := ["Das Schwein", "Der Pinguin", "Der Affe", "Der Frosch", "Das Huhn", "Das Wasserschwein"]
const UNSINN := ["Könnt ihr leiser spielen? Ich telefoniere.", "Habt ihr auch was mit Käse?", "Der vor mir ist zu groß. Bitte absägen.", "Ich bin nur wegen der Snacks hier.", "Spielt mal was ohne Töne!",
	"Mein Hut ist weg. Er war aus Kohl. Ich habe Hunger.", "Seid ihr die Klempner?", "Bitte einmal mit allem und scharf.", "Meine Oma spielt das schneller.", "Ich habe geklatscht. Bitte Quittung."]
const RAD := ["Wer hat mein Fahrrad? Es ist rot und hat einen Korb.", "Mein Fahrrad ist immer noch weg! Ich bin zu Fuß da. Ich habe sehr kurze Beine.", "Ich sehe mein Fahrrad! Es fliegt gerade über die Köpfe!",
	"Fahrrad ist wieder da. Danke! Jetzt fehlt mein Boot.", "Das Boot war in der Badewanne. Alles gut. Schönes Konzert!"]

var liste: Array = []           # diese Pause: [[Text, Absender, Lied-Nummer oder -1], ...]
var seit := -1.0
var pause_key := -1             # Host: nach diesem Lied kamen schon Zettel
var wunsch := ["", -1]          # Host: Lied, Absender
var gezahlt := -1
var papier: MeshInstance3D
var schrift_: Label3D
var gezeigt := -1


# ---------------------------------------------------------------- Host

func daten() -> Dictionary:
	return {"n": 0, "rad": 0}.merged(main.prog.get("bandzettel", {}), true)


func _merken(d: Dictionary) -> void:
	main.prog["bandzettel"] = d
	main.sync_prog.rpc(main.prog)


func _host() -> void:
	var b: Node = fk.bandheld
	if b.wer.is_empty() or main.juke.playing or b.fremd() or b.uebt != 0 or str(b.lied_da[0]) == "" or pause_key == b.lied_da[1] or b.pause_t < ERST_S:
		return
	pause_key = b.lied_da[1]
	if randf() < OFT:
		var z := _aussuchen()
		if z[0][2] == -2:   # die Geschichte mit dem Fahrrad geht weiter
			var d := daten()
			d.rad = mini(int(d.rad) + 1, RAD.size())
			_merken(d)
		werfen.rpc(z)


## Zwei Zettel: Unsinn oder Fahrrad, dann ein Liedwunsch. Fahrrad-Zettel haben -2 statt der Lied-Nummer
func _aussuchen() -> Array:
	var r := int(daten().rad)
	var erst: Array = [RAD[r], 1, -2] if r < RAD.size() and randf() < 0.55 else [UNSINN.pick_random(), randi() % WER.size(), -1]
	return [erst, ["", randi() % WER.size(), fk.bandwahl.zufall()]]


@rpc("any_peer", "call_local", "reliable")
func req_spielen() -> void:
	if multiplayer.is_server():
		erfuellen(main._sender())


func erfuellen(s: int) -> bool:
	var b: Node = fk.bandheld
	if not b.wer.has(s) or liste.size() < 2 or main.juke.playing or b.fremd() or main.band_pause() or fk.bandwahl.sucht != 0 and fk.bandwahl.sucht != s:
		return false
	var i: int = liste[1][2]
	wunsch = [b.lieder()[i], liste[1][1]]
	b.pause_t = 0.0
	fk.bandwahl.gewaehlt.rpc(s, fk.bandwahl.AUSSUCHEN, wunsch[0])
	b._spiel_lied(i, s)
	return true


## Aus bandhut.trinkgeld: so viel mehr liegt im Hut, wenn der Wunsch geklappt hat
func mal(titel: String, q: float) -> float:
	return MEHR if wunsch[1] >= 0 and titel == wunsch[0] and q >= GUT else 1.0


## Aus bandheld.ergebnis
func fertig(s: int, titel: String, q: float) -> void:
	if wunsch[1] < 0 or gezahlt == fk.bandheld.lied_da[1]:
		return
	gezahlt = fk.bandheld.lied_da[1]
	if mal(titel, q) > 1.0:
		var d := daten()
		d.n = int(d.n) + 1
		var gabe := ""
		if int(d.n) % GESCHENK_JE == 0:
			gabe = GABEN[(int(d.n) / GESCHENK_JE - 1) % GABEN.size()]
			main._give(s, gabe, 1)
		_merken(d)
		freut.rpc(int(wunsch[1]), gabe)
	get_tree().create_timer(3.0).timeout.connect(func(): wunsch = ["", -1])   # erst wenn alle Ergebnisse da sind


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func werfen(l: Array) -> void:
	liste = l
	seit = 0.0
	gezeigt = -1


@rpc("authority", "call_local", "reliable")
func freut(wer: int, gabe: String) -> void:
	if headless or not fk.bandheld.spiele:
		return
	var nm := tr(WER[clampi(wer, 0, WER.size() - 1)])
	fk.bandshow.sagen(tr("%s weint vor Glück. Wunsch erfüllt!") % nm if gabe == "" else tr("%s schenkt euch zum Dank: %s") % [nm, tr(str(main.ITEMS[gabe].name))])
	fk.bandpogo.toben(4.0)
	main.play_sfx("kicher", main.drum_p, -4.0)


## Der Wunsch klebt gerade da und man kann ihn erfüllen
func da() -> bool:
	return liste.size() > 1 and gezeigt == 1 and fk.bandwahl.bereit_zum_druecken()


func druecken() -> bool:
	if not da():
		return false
	req_spielen.rpc_id(1)
	return true


func eingabe(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode if e.physical_keycode != 0 else e.keycode) in [KEY_5, KEY_KP_5] or e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER]:
		return druecken()
	return false


func text(i: int) -> String:
	return "%s\n\n%s" % [tr(liste[i][0]) if liste[i][2] < 0 else tr("Bitte, bitte spielt:\n%s!") % tr(str(fk.bandheld.lieder()[clampi(liste[i][2], 0, fk.bandheld.lieder().size() - 1)])), tr(WER[clampi(liste[i][1], 0, WER.size() - 1)])]


func _process(delta: float) -> void:
	if main == null or not main.in_game or fk.bandheld == null or main.juke == null or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host()
	if seit < 0.0:
		return
	seit += delta
	if main.juke.playing or fk.bandheld.wer.is_empty():   # es geht weiter, die Zettel wehen davon. Gilt auch beim Host, der selbst nicht mitspielt
		liste = []
		seit = -1.0
	if headless or not fk.bandheld.spiele or fk.bandheld.cam == null:
		return
	if papier == null:
		_bauen()
	papier.visible = seit >= 0.0 and fk.bandwahl.da()
	if not papier.visible:
		return
	var i := mini(int(seit / JE_S), liste.size() - 1)
	if i != gezeigt:
		gezeigt = i
		schrift_.text = text(i)
		main.play_sfx("papier", null, -4.0, randf_range(0.8, 1.1))
		if liste[i][2] == -2 and liste[i][0] == RAD[2]:
			fk.bandpogo.rad_los()
	var t := seit - i * JE_S
	var q := smoothstep(0.0, 0.55, t)
	var ziel := Vector3(0.58, 0.02, -1.25) if main.mobile else Vector3(0.8, -0.31, -1.25)   # am Handy über den großen Tasten
	papier.position = Vector3(1.6, 0.5, -5.0).lerp(ziel, q) + Vector3(sin(t * 11.0) * 0.25, sin(q * PI) * 0.4, 0) * (1.0 - q)
	papier.scale = Vector3.ONE * (0.85 if main.mobile else 1.0)
	papier.rotation = Vector3(0.06 * sin(t * 2.3), -0.16 + 0.03 * sin(t * 1.7), lerpf(5.0, 0.05, q) + (0.12 * exp(-(t - 0.55) * 7.0) * sin(t * 40.0) if t > 0.55 else 0.0))
	if t > 0.5 and t - delta <= 0.5:
		main.play_sfx("st_patsch", null, -8.0, 1.3)


func _bauen() -> void:
	var m := BK.new(8)
	m.kiste(Vector3.ZERO, Vector3(0.62, 0.46, 0.008), BK.f("f7edcf"))
	m.kiste(Vector3(0.27, 0.2, 0.004), Vector3(0.09, 0.07, 0.006), BK.f("dcc896"), Vector3(0, 0, 0.7))
	for i in 4:
		m.kiste(Vector3(0, 0.12 - i * 0.085, 0.0045), Vector3(0.54, 0.004, 0.002), BK.f("b9cfe0"))
	papier = MeshInstance3D.new()
	papier.set_meta("im_saal", true)
	papier.mesh = m.mesh("Zettel", fk.bandshow.BUEHNE.stoff(0))
	papier.layers = fk.bandheld.ruhe.saal.BIT
	papier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fk.bandheld.cam.add_child(papier)
	schrift_ = fk.schild(papier, "", Vector3(0, 0, 0.012), 34, Color(0.2, 0.16, 0.4), 0.0)
	schrift_.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	schrift_.pixel_size = 0.0011
	schrift_.width = 510.0
	schrift_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	schrift_.set_meta("im_saal", true)
	schrift_.layers = fk.bandheld.ruhe.saal.BIT


## Aus bandheld_bild.gd: die Taste unter dem Zettel. Am Handy ist es eine große Taste (touch.gd)
func hinweis(a: Control, g: Vector2) -> void:
	if not da() or main.mobile:
		return
	var m := Vector2(g.x - 262.0, g.y - 96.0)
	a.draw_style_box(main.guistil.leiste_sb(false), Rect2(m, Vector2(236, 46)))
	a.draw_style_box(main.guistil.taste_sb(), Rect2(m + Vector2(6, 6), Vector2(34, 34)))
	a._text("5", m + Vector2(23, 31), 21, a.GOLD, true)
	a._text(tr("Spielen wir!"), m + Vector2(50, 30), 18, a.CREME)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var b: Node = fk.bandheld
	if main.band_pause() or b.fremd() or not b.wer.is_empty() or main.juke.playing and not main.juke.auto:
		return f
	var ich: int = main._my_id()
	var merk := [main.prog.get("bandzettel"), b.wer, b.lied_da]
	main.juke.stop()
	main.prog.erase("bandzettel")
	b.wer = {ich: [0, 0, 0, 0]}
	b.lied_da = ["Prüfung", 77]
	for k in 60:
		var z := _aussuchen()
		if z.size() != 2 or z[1][2] < 0 or z[1][2] >= b.lieder().size():
			f.append("bandzettel: komischer Zettel %s" % [z])
			break
	liste = [["Quatsch", 0, -1], ["", 2, 4]]
	if erfuellen(987) or not erfuellen(ich) or main.juke.title != b.lieder()[4]:
		f.append("bandzettel: der Wunsch wird nicht gespielt")
	b.lied_da = [main.juke.title, main.juke.start_ms]
	if mal(main.juke.title, 0.3) != 1.0 or mal(main.juke.title, 0.9) != MEHR:
		f.append("bandzettel: Lohn für den Wunsch")
	fertig(ich, main.juke.title, 0.9)
	fertig(ich, main.juke.title, 0.9)
	if int(daten().n) != 1:
		f.append("bandzettel: erfüllt %s" % [daten()])
	main.juke.stop()
	liste = []
	wunsch = ["", -1]
	gezahlt = -1
	b.wer = merk[1]
	b.lied_da = merk[2]
	if merk[0] == null:
		main.prog.erase("bandzettel")
	else:
		main.prog["bandzettel"] = merk[0]
	return f


func posen() -> void:
	main.shot_posen.append(["bt_zettel", func():
		await fk.bandheld._szene(3, 15200.0)
		await get_tree().create_timer(0.8).timeout
		main.juke.stop()
		fk.bandheld.bild_t = -1.0
		fk.bandheld.pause_t = -99.0
		pause_key = fk.bandheld.lied_da[1]
		werfen([[RAD[1], 1, -2], ["", 0, 4]])
		await get_tree().create_timer(2.6).timeout])
	main.shot_posen.append(["bt_wunsch", func():
		fk.bandheld.pause_t = -99.0
		await get_tree().create_timer(3.0).timeout])
