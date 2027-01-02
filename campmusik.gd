extends Node
## Update 159 Musik im Camp (Band = Adrians Lieblingsplatz, die Band selbst bleibt, wie sie ist):
## - Instrumenten-Ständer neben der Bühne: Banjo, Geige, Akkordeon, Flöte, Trommel und die Frosch-Orgel. [E] nehmen, Tasten 1 bis 8 spielen,
##   alle hören und sehen es. [R] nimmt ein Lied auf (Fritz zählt vor, die Töne rasten auf Achtel ein).
## - Trichter: eure Lieder. Die ganze Band spielt sie (bandsatz.gd macht die Begleitung) oder sie laufen beim Hacken mit.
## - Tänzer kommen vom Weg auf den freien Platz westlich vom Feuer, je besser gespielt wird, desto mehr.
## - Abends quaken die Frösche am Teich im Takt und im Akkord des Liedes.
## Daten: main.prog.eigene_lieder [{t, by, i, n: [Note, Beginn, Länge in Achteln, ...]}], main.prog.hackmusik {Name: Schlüssel}

const SATZ := preload("res://bandsatz.gd")
const FIGUREN := preload("res://figuren.gd")
const LP := preload("res://lagerplan.gd")
const GLB := "campleben159"
const PLATZ := AABB(Vector3(-1.5, 0, -0.45), Vector3(3.0, 1.9, 0.9))
const STAND := Vector3(12.5, 0, -4.3)       # vom Feuer aus: hinter der Bühne an der Oststraße, zur Straße gedreht
const TRICHTER := Vector3(13.2, 0, 4.2)     # gegenüber
const TANZ := Vector3(-8.0, 0, -1.0)        # Tanzfläche, vom Feuer aus
const WEG_WEST := Vector3(-22.0, 0, 0)
const WEIT := 45.0                          # so weit vom Ständer darf man das Instrument tragen
const HOER := 60.0
const NOTEN := [60, 62, 64, 65, 67, 69, 71, 72]
const NOTEN_NAME := ["C", "D", "E", "F", "G", "A", "H", "C"]
const FARBEN := [Color(0.87, 0.3, 0.25), Color(0.93, 0.55, 0.2), Color(0.95, 0.78, 0.25), Color(0.5, 0.72, 0.3), Color(0.3, 0.65, 0.6), Color(0.33, 0.5, 0.8), Color(0.55, 0.4, 0.75), Color(0.85, 0.42, 0.6)]
## [Name, Text, Modell-Datei, Modell]
const INSTR := [["Banjo", "Fröhlich und ein bisschen frech.", "spass", "IBanjo"], ["Geige", "Kratzt nur, wenn Opa zuhört.", "spass", "IGeige"], ["Akkordeon", "Ziehen, drücken, lächeln.", "spass", "IAkkoSeite"],
	["Flöte", "Tiki schaut ganz genau zu.", "spass", "IFloete"], ["Trommel", "Acht Schläge, acht Klänge.", "spass", "Trommel"], ["Froschorgel", "Acht Frösche, acht Töne. Quak!", "tiere", "Frosch"]]
const BILDER := ["mu_banjo", "mu_geige", "mu_akkordeon", "mu_floete", "mu_trommel", "mu_frosch"]
const TROMMEL := 4
const HOLZ_AB := 10       # Update 170: ab hier Instrumente aus eigenem Holz
const FROSCH := 5
const ORGEL := 36         # Update 180: die Kristall-Orgel in Zone 24, man spielt sie dort (spaet_orgel.gd)
const SCHLAGE := [["conga", 0.8], ["bongo", 0.7], ["bongo", 1.0], ["bongo", 1.5], ["slap", 1.0], ["holzblock", 1.0], ["schelle", 1.0], ["becken", 1.0]]
const GM := [36, 41, 45, 48, 38, 76, 42, 49]  # dieselben acht Schläge für die Band
const BPM := 110.0
const ACHTEL := 60000.0 / BPM / 2.0
const MAX_ACHTEL := 256
const MAX_TOENE := 240
const MAX_LIEDER := 12
const TITEL := ["Axt-Polka", "Schnarch-Walzer", "Bananen-Marsch", "Sägemehl-Blues", "Affen-Ballade", "Feuerfunken-Lied", "Regenwurm-Reggae", "Stiefel-Stampfer", "Mondschein-Säge", "Kokos-Klopfer", "Lied vom dicken Baum", "Krummes Ständchen", "Wilde Wurzel", "Morgen-Gähner", "Rinden-Rock", "Pilz-Serenade"]
const TAENZER := [["affe", 0, ""], ["holz", 4, "Hut_pflanzer"], ["affe", 0, "Hut_saeger"], ["holz", 7, ""], ["holz", 2, "Hut_koehler"], ["affe", 0, "Hut_spaeher"], ["holz", 9, ""], ["affe", 0, "Hut_faeller"]]

var main: Node
var fk: Node
var node: Node3D
var headless := DisplayServer.get_name() == "headless"
var trichter: Node3D
var horn: Node3D
var haelt := {}             # Spieler-Nummer -> [Instrument, ms der letzten Meldung]
var ton_ms := {}            # Spieler-Nummer -> ms des letzten Tons (Host und Gäste)
var ton_i := {}             # Spieler-Nummer -> letzte Taste
var ich := -1               # mein Instrument, -1 = keins
var leiste: Control
var tasten: Array = []
var status: Label
var an := {}                # Taste -> ms gedrückt seit
var auf := false            # nimmt gerade auf
var auf_ms := 0             # ms der ersten Eins nach dem Vorzählen
var auf_toene: Array = []   # [Note, Beginn, Länge]
var auf_schlag := -99
var titel_i := 0
var fenster := "stand"
var klang_da := {}          # Instrument -> AudioStreamWAV (gebaut auf NOTEN[4])
var klang_faden := -1
var pl: Array = []          # eigene Stimmen
var pl_i := 0
var tanz_n := 0             # so viele tanzen (vom Host)
var kombo := {}             # Host: Spieler-Nummer -> [Kombo, ms]
var acc := 0.0
var send_acc := 0.0
var taenzer: Array = []     # {f, p, ziel, da}
var chor_i := -1
var hm_key := ""            # Musik beim Hacken
var hm_ev := PackedInt32Array()
var hm_instr := 0
var hm_i := 0
var hm_t := 0.0
var hm_rest := 0.0
var ego: Node3D


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "InstrumentenStaender"
	main.add_child(node)
	var feuer: Vector3 = main._flat(main.FIRE_POS)
	node.position = feuer + STAND
	node.rotation.y = PI
	fk.teil(node, GLB, "InstrStaender", Vector3.ZERO)
	trichter = Node3D.new()
	trichter.name = "Trichter"
	main.add_child(trichter)
	trichter.position = feuer + TRICHTER
	trichter.rotation.y = 0.0
	horn = fk.teil(trichter, GLB, "Trichter", Vector3.ZERO)
	fk.kollision(node, [[Vector3(2.7, 1.8, 0.4), Vector3(0, 0.9, 0)]])
	fk.kollision(trichter, [[Vector3(0.8, 1.6, 0.8), Vector3(0, 0.8, 0)]])
	main.lplan.deko.append([node.position, 1.6])
	main.lplan.deko.append([trichter.position, 0.6])
	fk.teil(node, "spass", "IBanjo", Vector3(0.95, 1.12, -0.2), 0.0, 0.8).rotation.z = 0.12
	var g: Node3D = fk.teil(node, "spass", "IGeige", Vector3(0.35, 0.95, -0.2), 0.0, 0.95)
	g.rotation = Vector3(PI / 2, 0, 0)
	fk.teil(node, "spass", "IAkkoSeite", Vector3(-0.42, 0.62, -0.22), PI, 0.9)
	fk.teil(node, "spass", "IAkkoSeite", Vector3(-0.2, 0.62, -0.22), 0.0, 0.9)
	fk.teil(node, "spass", "IFloete", Vector3(-0.95, 1.45, -0.2), 0.0, 1.0).rotation.x = -PI / 2 + 0.1
	fk.teil(node, "spass", "Trommel", Vector3(-0.98, 0.36, -0.2), 0.0, 0.55)
	fk.teil(node, "tiere", "Frosch", Vector3(0.95, 0.36, -0.2), 0.0, 1.5)
	if headless:
		return
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_db = 0.0
		p.max_distance = HOER + 10.0
		p.bus = main.juke.band_bus() if main.juke else "Master"
		main.add_child(p)
		pl.append(p)
	klang_faden = WorkerThreadPool.add_task(_klaenge)


func _exit_tree() -> void:
	if klang_faden >= 0:
		WorkerThreadPool.wait_for_task_completion(klang_faden)
	if is_instance_valid(leiste) and leiste.get_parent() == null:
		leiste.free()


var _neu := {}

func _klaenge() -> void:
	for i in [0, 1, 2, FROSCH, ORGEL]:
		_neu[i] = _welle(i)


## Ein Ton je Instrument (G4), die anderen sieben liegen höchstens eine Quinte daneben
static func _welle(i: int) -> AudioStreamWAV:
	var rate := 22050
	var f := roundf(440.0 * pow(2.0, (67 - 69) / 12.0))
	var halten := i in [1, 2, ORGEL]
	var n := int(rate * (1.4 if halten else (1.0 if i == 0 else 0.38)))
	var b := PackedByteArray()
	b.resize(n * 2)
	for s in n:
		var t := float(s) / rate
		var x := 0.0
		match i:
			0:  # Banjo: heller Zupfer, hohe Obertöne weg, Fell brummt mit
				for k in range(1, 10):
					x += sin(TAU * f * k * t * (1.0 + 0.0003 * k * k)) * exp(-t * (3.2 + 1.7 * k)) / pow(k, 0.55)
				x = x * 0.3 + sin(TAU * 260.0 * t) * exp(-t * 22.0) * 0.25
			1:  # Geige: Sägezahn, warm, Vibrato geht in einer Sekunde genau auf
				var ph := TAU * f * t + 0.55 * clampf((t - 0.15) * 4.0, 0.0, 1.0) * sin(TAU * 5.0 * t)
				for k in range(1, 11):
					x += sin(ph * k) / k * [0, 1.0, 0.95, 1.1, 0.6, 0.55, 0.7, 0.35, 0.25, 0.2, 0.12][k]
				x *= 0.24 * minf(1.0, t / 0.07)
			2:  # Akkordeon: zwei Zungen, die leicht schweben
				for k in [1, 2, 3, 4, 5, 7]:
					x += (sin(TAU * f * k * t) + sin(TAU * (f + 3.0) * k * t)) / pow(k, 0.95)
				x *= 0.15 * minf(1.0, t / 0.04)
			ORGEL:  # Kristall: vorne ein Glöckchen, dahinter reine, helle Orgeltöne
				for k in [1, 2, 3, 4, 6, 8]:
					x += sin(TAU * f * k * t) / pow(k, 1.15)
				x = x * 0.3 * minf(1.0, t / 0.03) + sin(TAU * f * 5.4 * t) * exp(-t * 14.0) * 0.22
			_:  # Frosch: knarrt mit 34 Schlägen in der Sekunde und zieht am Ende hoch
				var ph2 := TAU * f * (t + 0.10 * t * t)
				for k in range(1, 6):
					x += sin(ph2 * k) / k
				x *= 0.34 * (0.35 + 0.65 * absf(sin(TAU * 17.0 * t))) * minf(1.0, t / 0.02) * minf(1.0, (0.38 - t) / 0.07)
		if not halten and i == 0:
			x *= minf(1.0, (1.0 - t) * 12.0)
		b.encode_s16(s * 2, int(clampf(x, -1.0, 1.0) * 29000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = b
	if halten:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = int(rate * 0.4)
		w.loop_end = n
	return w


# ---------------------------------------------------------------- Klingen

## Ein Ton eines Instruments an einem Ort. note: MIDI-Nummer, bei der Trommel 0 bis 7
func klinge(instr: int, note: int, wo: Vector3, db: float, dauer: int) -> void:
	if headless or main.juke == null:
		return
	if instr == TROMMEL:
		var s: Array = SCHLAGE[note % 8]
		main.play_sfx(s[0], wo, db - 4.0, s[1], true)
		return
	if pl.is_empty():
		return
	var st: AudioStream
	var hoehe := 1.0
	if instr >= HOLZ_AB and instr != ORGEL:
		st = fk.klangholz.klang(instr)
		if st == null:
			return
		hoehe = pow(2.0, (note - NOTEN[4]) / 12.0)
	elif instr == 3:
		var k: Array = main.juke.klang(main.juke.FLOETE + note + 12)
		st = k[0]
		hoehe = k[1]
	elif klang_da.has(instr):
		st = klang_da[instr]
		hoehe = pow(2.0, (note - NOTEN[4]) / 12.0)
	else:
		return
	pl_i = (pl_i + 1) % pl.size()
	pl[pl_i].global_position = wo
	main.juke.halte(pl[pl_i], st, hoehe, db, dauer, 120)


# ---------------------------------------------------------------- Instrument nehmen und spielen

func nehmen(i: int) -> void:
	main.open_overlay("")
	ich = i
	halten.rpc(i)
	_leiste_zeigen()
	main.play_sfx("pop", null, -6.0, 1.2)


func weglegen() -> void:
	if ich < 0:
		return
	if auf:
		_auf_ende(false)
	ich = -1
	an.clear()
	halten.rpc(-1)
	if leiste:
		leiste.visible = false


## Wer hält was? Jeder meldet es selbst und alle drei Sekunden noch einmal (für Spieler, die später kommen)
@rpc("any_peer", "call_local", "reliable")
func halten(i: int) -> void:
	var s: int = main._sender()
	if not gibt(i):
		haelt.erase(s)
	else:
		if i >= HOLZ_AB and i != ORGEL:
			fk.klangholz.vorbereiten(i)
		haelt[s] = [i, Time.get_ticks_msec()]


@rpc("any_peer", "call_local", "reliable")
func ton(k: int, dauer: int) -> void:
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if k < 0 or k > 7 or not haelt.has(s) or (s != main._my_id() and jetzt - int(ton_ms.get(s, -999)) < 25 and ton_i.get(s) == k):  # zwei Tasten auf einmal sind erlaubt
		return
	ton_ms[s] = jetzt
	ton_i[s] = k
	var p = main._player(s)
	if haelt[s][0] == ORGEL:
		orgel().getippt(s, k)
		return
	if headless or p == null or main.local_player == null or p.global_position.distance_to(main.local_player.global_position) > HOER:
		return
	var i: int = haelt[s][0]
	klinge(i, k if i == TROMMEL else NOTEN[k], p.global_position + Vector3(0, 1.1, 0), -5.0, clampi(dauer, 90, 1500))


func _druck(k: int, runter: bool) -> void:
	var jetzt := Time.get_ticks_msec()
	if runter:
		if an.has(k):
			return
		an[k] = jetzt
		ton.rpc(k, 420)
		if k < tasten.size():
			tasten[k].modulate = Color(1.5, 1.5, 1.3)
			create_tween().tween_property(tasten[k], "modulate", Color.WHITE, 0.25)
	elif an.has(k):
		if auf and auf_toene.size() < MAX_TOENE and int(an[k]) > auf_ms - int(ACHTEL):
			var von := maxi(0, roundi((int(an[k]) - auf_ms) / ACHTEL))
			auf_toene.append([k if ich == TROMMEL else NOTEN[k], von, clampi(roundi((jetzt - int(an[k])) / ACHTEL), 1, 8)])
		an.erase(k)


func _input(ev: InputEvent) -> void:
	if ich < 0 or headless or main.overlay_kind != "":
		return
	if ev is InputEventKey and not ev.echo:
		var k: int = ev.physical_keycode - KEY_1
		if k >= 0 and k < 8:
			_druck(k, ev.pressed)
			get_viewport().set_input_as_handled()
			return
		if ev.physical_keycode == KEY_R:
			if ev.pressed:
				_aufnahme()
			get_viewport().set_input_as_handled()
			return
	if ev.is_action_pressed("interact"):
		weglegen()
		get_viewport().set_input_as_handled()


func _leiste_zeigen() -> void:
	if leiste == null:
		_leiste_bauen()
	leiste.visible = true
	_leiste_platz()   # gleich, sonst liegt sie ein Bild lang auf der Leiste mit der Axt
	for k in 8:
		(tasten[k] as Button).text = ("%d" % (k + 1)) if ich == TROMMEL else ("%s" % NOTEN_NAME[k] if main.mobile else "%d\n%s" % [k + 1, NOTEN_NAME[k]])
	_status()


func _leiste_platz() -> void:
	# schmales Handy, Tablet: über Joystick und [Weglegen]
	leiste.offset_bottom = -250.0 if main.mobile and main.ui_root.size.x < 1400.0 else -120.0


func _leiste_bauen() -> void:
	leiste = PanelContainer.new()
	leiste.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
	leiste.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	leiste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(leiste)
	var v := VBoxContainer.new()
	leiste.add_child(v)
	status = main.guistil._label(v, "", 20, main.guistil.INK, true)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	for k in 8:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(70, 84)
		b.add_theme_font_size_override("font_size", 24)
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, main.guistil.schild(FARBEN[k], FARBEN[k].darkened(0.45), 10, 4))
		for z in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(z, Color(0.16, 0.08, 0.02))
		b.button_down.connect(_druck.bind(k, true))
		b.button_up.connect(_druck.bind(k, false))
		h.add_child(b)
		tasten.append(b)
	if main.mobile:
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(r)
		main.guistil.knopf(r, "Aufnehmen", true, _aufnahme)
		main.guistil.knopf(r, "Weglegen", true, weglegen)


func _status() -> void:
	if auf:
		var s := floori((Time.get_ticks_msec() - auf_ms) / (ACHTEL * 2.0))
		status.text = tr("Gleich geht es los: %d") % (-s) if s < 0 else tr("Aufnahme läuft  ") + "● ○ ○ ○".split(" ")[s % 4].repeat(1) + tr("   %d Töne") % auf_toene.size()
	else:
		status.text = instr_name(ich) + (tr(": Tipp auf die bunten Felder.") if main.mobile else tr(": Mit 1 bis 8 spielen, [R] nimmt dein Lied auf, [E] legt es weg."))


# ---------------------------------------------------------------- Aufnehmen

func _aufnahme() -> void:
	if auf:
		_auf_ende(true)
		return
	if eigene().size() >= MAX_LIEDER:
		main.notify_local("Das Liederheft ist voll. Lösch am Trichter erst ein Lied.")
		return
	auf = true
	auf_toene = []
	auf_schlag = -99
	auf_ms = Time.get_ticks_msec() + int(ACHTEL * 8.0)
	main.notify_local("Fritz zählt bis vier, dann spielst du. Mit [Aufnehmen] hörst du auf." if main.mobile else "Fritz zählt bis vier, dann spielst du. Mit [R] hörst du auf.")


func _auf_ende(zeigen: bool) -> void:
	for k in an.keys():
		_druck(k, false)
	auf = false
	if not zeigen:
		return
	if auf_toene.size() < 4:
		main.notify_local("Das waren zu wenige Töne. Spiel mindestens vier.")
		_status()
		return
	titel_i = randi() % TITEL.size()
	fenster = "fertig"
	fk.oeffnen(self, orgel().mitte() if ich == ORGEL else node.global_position)


## Aufnahme: Leere Takte am Anfang weg, nach Beginn sortiert, als flache Liste
static func ordnen(t: Array) -> PackedInt32Array:
	var l := t.duplicate()
	l.sort_custom(func(a, b): return a[1] < b[1])
	var ab := int(l[0][1]) / 8 * 8
	var out := PackedInt32Array()
	for e in l:
		if e[1] - ab < MAX_ACHTEL:
			out.append_array([e[0], e[1] - ab, e[2]])
	return out


## Gibt es dieses Instrument? 0 bis 5 vom Ständer, ab 11 aus der Klangwerkstatt (klangholz.gd: 10 + Zone)
static func gibt(i: int) -> bool:
	return i == ORGEL or i >= 0 and i < INSTR.size() or i > HOLZ_AB and i <= HOLZ_AB + 25


func orgel() -> Node:
	return main.draussen.spaet.dinge[24]


func instr_name(i: int) -> String:
	if i == ORGEL:
		return tr("Kristallorgel")
	return tr(INSTR[i][0]) if i < HOLZ_AB else fk.klangholz.titel(i)


static func bild(i: int) -> String:
	return "sz_24" if i == ORGEL else BILDER[i]


static func gueltig(i: int, n: PackedInt32Array) -> bool:
	if not gibt(i) or n.size() % 3 != 0 or n.size() < 12 or n.size() > MAX_TOENE * 3:
		return false
	var vor := 0
	for k in range(0, n.size(), 3):
		if n[k + 1] < vor or n[k + 1] >= MAX_ACHTEL or n[k + 2] < 1 or n[k + 2] > 8 or (n[k] < 0 or n[k] > 7 if i == TROMMEL else not n[k] in NOTEN):
			return false
		vor = n[k + 1]
	return true


## Eigenes Lied -> Dreiergruppen für Fritz und die Band (wie jukebox.text_notes)
static func als_lied(l: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ende := 8
	var n: Array = l.n
	for k in range(0, n.size() - 2, 3):
		var w := SATZ.wort(GM[int(n[k]) % 8], 0, 0, 96, true) if int(l.i) == TROMMEL else int(n[k])
		out.append_array([w, int(int(n[k + 1]) * ACHTEL), int(int(n[k + 2]) * ACHTEL * 0.9)])
		ende = maxi(ende, int(n[k + 1]) + int(n[k + 2]))
	for k in ceili(ende / 8.0) * 4:
		out.append_array([SATZ.META | int(k % 4 == 0), int(k * ACHTEL * 2.0), int(ACHTEL * 2.0)])
	return out


func eigene() -> Array:
	return main.prog.get("eigene_lieder", [])


@rpc("any_peer", "call_local", "reliable")
func req_speichern(t: int, i: int, n: PackedInt32Array) -> void:
	if multiplayer.is_server() and speichern(main._sender(), t, i, n):
		main.sync_prog.rpc(main.prog)


func speichern(s: int, t: int, i: int, n: PackedInt32Array) -> bool:
	if t < 0 or t >= TITEL.size() or not gueltig(i, n) or eigene().size() >= MAX_LIEDER:
		return false
	var titel := str(TITEL[t])
	var nr := 2
	while eigene().any(func(l): return l.t == titel):
		titel = "%s %d" % [TITEL[t], nr]
		nr += 1
	main.prog["eigene_lieder"] = eigene() + [{"t": titel, "by": main._pname(s), "i": i, "n": Array(n)}]
	main._send_team(0, "%s hat ein Lied geschrieben: %s. Hört es euch am Trichter an!" % [main._pname(s), titel])
	return true


@rpc("any_peer", "call_local", "reliable")
func req_loeschen(titel: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	main.prog["eigene_lieder"] = eigene().filter(func(l): return l.t != titel or (l.by != main._pname(s) and s != 1))
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_hackmusik(k: String) -> void:
	if not multiplayer.is_server() or k.length() > 60:
		return
	var h: Dictionary = main.prog.get("hackmusik", {}).duplicate()
	h[main._pname(main._sender())] = k
	main.prog["hackmusik"] = h
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Musik beim Hacken

func _hackmusik(delta: float) -> void:
	var key := str(main.prog.get("hackmusik", {}).get(fk.ich(), ""))
	if key != hm_key:
		hm_key = key
		hm_i = 0
		hm_t = 0.0
		hm_ev = PackedInt32Array()
		var d := PackedInt32Array()
		hm_instr = -1
		if key.begins_with("e:"):
			for l in eigene():
				if "e:" + str(l.t) == key:
					d = als_lied(l)
					hm_instr = int(l.i)
		elif key.begins_with("s:"):
			for so in main.juke.SONGS:
				if "s:" + str(so.t) == key:
					d = main.juke.text_notes(so.n, so.bpm)
		if d.size() >= 9:
			hm_ev = SATZ.gitarre(SATZ.satz(d))
	if hm_ev.is_empty():
		return
	var lp = main.local_player
	hm_rest = 4.5 if lp.chopping else hm_rest - delta
	if hm_rest <= 0.0 or (main.juke.playing and lp.global_position.distance_to(main.FIRE_POS) < 45.0):
		return
	hm_t += delta * 1000.0
	var wo: Vector3 = lp.global_position + Vector3(0, 2.0, 0)
	while hm_i < hm_ev.size() and hm_ev[hm_i] <= hm_t:
		if hm_t - hm_ev[hm_i] < 250.0:
			var n := hm_ev[hm_i + 2]
			var lead := hm_ev[hm_i + 4] & SATZ.LEAD != 0
			if lead and hm_instr >= 0 and hm_instr != TROMMEL:
				klinge(hm_instr, n, wo, -13.0, hm_ev[hm_i + 3])
			else:
				main.juke.zupfe(_hm_saiten(lp), n, not lead, -13.0 if lead else -17.0, hm_ev[hm_i + 3])
		hm_i += SATZ.FELD
	if hm_i >= hm_ev.size():
		hm_i = 0
		hm_t = -900.0


var _saiten := {}

func _hm_saiten(lp: Node3D) -> Dictionary:
	if _saiten.is_empty() or not is_instance_valid(_saiten.v[0]):
		_saiten = main.juke.saiten_bauen(lp, 8, 10.0, 20.0)
	return _saiten


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null or main.juke == null:
		return
	if klang_faden >= 0 and WorkerThreadPool.is_task_completed(klang_faden):
		WorkerThreadPool.wait_for_task_completion(klang_faden)
		klang_faden = -1
		klang_da = _neu
	acc += delta
	if acc > 1.0:
		acc = 0.0
		_sekunde()
	if headless or main.local_player == null:
		return
	if ich >= 0:
		_ich_tick()
	_hackmusik(delta)
	var lp: Vector3 = main.local_player.global_position
	if horn and lp.distance_to(horn.global_position) < 40.0:  # der Trichter wippt mit
		horn.scale.y = 1.0 + (0.035 * sin(main.juke.puls() * TAU) if main.juke.playing else 0.0)
	_tanzen(delta, lp)
	_froesche(lp)
	_ego_bild()


func _sekunde() -> void:
	var jetzt := Time.get_ticks_msec()
	for p in haelt.keys():
		if main._player(p) == null or (p != main._my_id() and jetzt - int(haelt[p][1]) > 15000):
			haelt.erase(p)
	send_acc += 1.0
	if ich >= 0 and fmod(send_acc, 3.0) < 1.0:
		halten.rpc(ich)
	if not headless and main.dorf and main.dorf.modus == "spielen":
		req_kombo.rpc_id(1, fk.bandheld.serie())
	if not multiplayer.is_server():
		return
	var n := 0
	var feuer: Vector3 = main.FIRE_POS
	if main.juke.playing and not main.juke.auto and not main.band_pause():
		n = 3
	var beste := 0
	for p in kombo.keys():
		if jetzt - int(kombo[p][1]) > 4000:
			kombo.erase(p)
		else:
			beste = maxi(beste, int(kombo[p][0]))
	if beste >= 4:
		n = maxi(n, 2) + beste / 3
	for p in haelt:  # wer selbst spielt, zieht auch Leute an
		var pn = main._player(p)
		if pn and pn.global_position.distance_to(feuer) < 25.0 and jetzt - int(ton_ms.get(p, -99999)) < 5000:
			n = maxi(n, 2) + 1
	if fk.campfest and fk.campfest.laeuft():
		n = TAENZER.size() if fk.campfest.gross else maxi(n, 4)
	if fk.bandtour.unterwegs():  # Update 170: die Band spielt woanders
		n = 0
	n = mini(n, TAENZER.size())
	if n != tanz_n or fmod(send_acc, 6.0) < 1.0:
		tanz.rpc(n)


@rpc("any_peer", "call_local", "reliable")
func req_kombo(n: int) -> void:
	if multiplayer.is_server():
		kombo[main._sender()] = [clampi(n, 0, 40), Time.get_ticks_msec()]


@rpc("authority", "call_local", "reliable")
func tanz(n: int) -> void:
	tanz_n = clampi(n, 0, TAENZER.size())


func _ich_tick() -> void:
	var lp = main.local_player
	if ich == ORGEL and main._flat(lp.global_position).distance_to(orgel().mitte()) > 9.0:
		weglegen()
		return
	if ich != ORGEL and main._flat(lp.global_position).distance_to(node.position) > WEIT:
		main.notify_local("Das Instrument bleibt bei der Band. Fritz hat es zurückgestellt.")
		weglegen()
		return
	if lp.chopping:  # wer zuschlägt, legt es weg
		weglegen()
		return
	leiste.visible = main.overlay_kind == ""
	_leiste_platz()
	if auf:
		var s := floori((Time.get_ticks_msec() - auf_ms) / (ACHTEL * 2.0))
		if s != auf_schlag:
			auf_schlag = s
			main.play_sfx("holzblock", null, -9.0, 1.5 if posmod(s, 4) == 0 else 1.1)
			_status()
			if s * 2 >= MAX_ACHTEL:
				_auf_ende(true)


# ---------------------------------------------------------------- Tänzer

func tanz_ort(k: int) -> Vector3:
	if not fk.bandheld.wer.is_empty():  # Update 184: vor der Bühne stehen die Notenbahnen, getanzt wird links und rechts
		return main._flat(main.dorf.anker_xf() * Vector3(-1.9 + (k / 2 % 4) * 1.1, 0, (4.4 + 1.3 * (k / 8)) * (1.0 if k % 2 == 0 else -1.0)))
	var a := k * TAU / TAENZER.size() + 0.2
	return main._flat(main.FIRE_POS) + TANZ + Vector3(cos(a), 0, sin(a)) * (2.1 if k % 2 == 0 else 1.15)


func _tanzen(delta: float, lp: Vector3) -> void:
	var nah: bool = lp.distance_to(main.FIRE_POS) < 75.0
	if taenzer.is_empty():
		if not nah or tanz_n == 0:
			return
		for k in TAENZER.size():
			var f := FIGUREN.bauen(main, main, TAENZER[k][0], main._flat(main.FIRE_POS) + WEG_WEST, 0.0, TAENZER[k][1], TAENZER[k][2])
			f.n.visible = false
			f.n.set_meta("darf_rein", true)
			taenzer.append(f)
	var puls: float = main.juke.puls()
	for k in taenzer.size():
		var f: Dictionary = taenzer[k]
		var n: Node3D = f.n
		var soll := k < tanz_n
		if not nah:
			n.visible = false
			continue
		var ziel: Vector3 = tanz_ort(k) if soll else main._flat(main.FIRE_POS) + WEG_WEST + Vector3(0, 0, (k % 4) * 0.9 - 1.4)
		var d: Vector3 = main._flat(ziel - n.position)
		if d.length() > 0.15:  # kommt oder geht: hüpft den Weg entlang
			if soll:
				n.visible = true
			var vor := n.position
			n.position = main.lplan.geh(f, vor, vor + d, delta * (3.6 if soll else 2.6), delta, true)   # um Häuser herum statt hindurch
			var u := n.position - vor
			if u.length_squared() > 0.000001:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-u.x, -u.z), minf(1.0, delta * 9.0))
			var g := Time.get_ticks_msec() * 0.012 + k
			f.k.position.y = absf(sin(g)) * 0.12
			if f.has("bein_l"):
				f.bein_l.rotation.x = -sin(g) * 0.7
				f.bein_r.rotation.x = sin(g) * 0.7
			f.arm_l.rotation = Vector3(sin(g) * 0.7, 0, 0)
			f.arm_r.rotation = Vector3(-sin(g) * 0.7, 0, 0)
			f.k.rotation = Vector3.ZERO
		elif not soll:
			n.visible = false
		else:
			_schritt(f, k, puls + k * 0.02, delta)
			if fk.bandheld.springt():
				f.k.position.y = absf(sin(puls * PI + k)) * 0.55


## Vier Tänze: Hüpfer, Winker, Dreher, Twist. Alle treffen den Schlag der Band
func _schritt(f: Dictionary, k: int, p: float, delta: float) -> void:
	var s := sin(p * PI)
	var hop := absf(s)
	var zur_mitte: Vector3 = main._flat(main.FIRE_POS) + TANZ - (f.n as Node3D).position
	var blick := atan2(-zur_mitte.x, -zur_mitte.z)
	var l := 0.4
	var r := 0.4
	f.k.rotation = Vector3.ZERO
	if f.has("bein_l"):
		f.bein_l.rotation.x = 0.0
		f.bein_r.rotation.x = 0.0
	match (k + int(p / 16.0)) % 4:
		0:
			f.k.position.y = hop * 0.28
			l = 2.6 + s * 0.4
			r = 2.6 - s * 0.4
		1:
			f.k.position.y = hop * 0.08
			f.k.rotation.z = s * 0.16
			l = 2.7 if s > 0.0 else 0.5
			r = 0.5 if s > 0.0 else 2.7
		2:
			f.k.position.y = hop * 0.14
			blick += p * PI / 2.0
			l = 1.5
			r = 1.5
		_:
			f.k.position.y = hop * 0.05
			f.k.rotation.y = s * 0.55
			l = 1.0 + s * 0.9
			r = 1.0 - s * 0.9
	var w := minf(1.0, delta * 14.0)
	f.n.rotation.y = lerp_angle(f.n.rotation.y, blick, minf(1.0, delta * 8.0))
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, l, w)
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, r, w)
	f.arm_l.rotation.z = -0.35
	f.arm_r.rotation.z = 0.35
	if f.kopf and f.art != "tukan":
		f.kopf.rotation.x = -0.18 * exp(-fposmod(p, 1.0) * 4.0)


# ---------------------------------------------------------------- Frosch-Chor am Teich

func abend() -> bool:
	return main.day_time > 0.72 or main.day_time < 0.22


func chor() -> bool:
	return abend() and not headless and main.local_player != null and main.tiere != null and not main.tiere.frogs.is_empty() and main.local_player.global_position.distance_to(main.tiere.frogs[0].home) < 85.0


## Je Achtel quakt höchstens ein Frosch: der dicke auf die Eins, die kleinen antworten. Töne aus dem Akkord, der gerade klingt
func _froesche(lp: Vector3) -> void:
	if not chor():
		return
	var spielt: bool = main.juke.playing and not main.band_pause()
	var a := int((main.juke.puls() if spielt else Time.get_ticks_msec() / (ACHTEL * 2.0)) * 2.0)
	if a == chor_i:
		return
	chor_i = a
	var fr: Array = main.tiere.frogs
	var wer: int = [0, -1, 1, 2, 0, 3, 1, -1, 0, -1, 2, 1, 4, 4, 3, -1][a % 16]
	if wer < 0 or wer >= fr.size():
		return
	var ak: Array = main.juke.akkord(main.juke.jetzt()) if spielt else [0, 4, 7]
	var note: int = 48 + int(ak[0]) + [0, int(ak[1]) + 12, int(ak[2]) + 12, 24, int(ak[1]) + 24][wer]
	while note > 79:
		note -= 12
	var n: Node3D = fr[wer].node
	klinge(FROSCH, note, n.global_position + Vector3(0, 0.3, 0), -6.0 if lp.distance_to(n.global_position) < 30.0 else -9.0, 380)
	var g := 1.6 if wer > 0 else 2.0
	var tw := n.create_tween()  # Backen auf, Kopf hoch
	tw.tween_property(n, "scale", Vector3(g * 1.3, g * 0.85, g * 1.2), 0.07)
	tw.tween_property(n, "scale", Vector3(g * 0.92, g * 1.15, g * 0.95), 0.1)
	tw.tween_property(n, "scale", Vector3.ONE * g, 0.14)


# ---------------------------------------------------------------- An der Figur (gitarre.arme ruft das für jeden Spieler)

## Instrument vor den Bauch, Arme dran. true = dieser Spieler spielt gerade eins
func arme(p: Node) -> bool:
	var alt := p.model.get_node_or_null("CampInstrument") as Node3D
	if not haelt.has(p.peer_id):
		if alt:
			alt.queue_free()
			alt.name = "weg"
			p.shown_sammel = -9  # Axt wieder in die Hand
			p.arm_l.rotation = Vector3(0, 0, -0.15)
			p.arm_r.rotation = Vector3(0, 0, 0.15)
		return false
	var i: int = haelt[p.peer_id][0]
	if alt == null or int(alt.get_meta("i")) != i:
		if alt:
			alt.queue_free()
			alt.name = "weg"
		alt = _bild(i)
		alt.name = "CampInstrument"
		p.model.add_child(alt)
	for t in p.tools:
		t.visible = false
	p.sammel.visible = false
	var seit: float = (Time.get_ticks_msec() - int(ton_ms.get(p.peer_id, -9999))) / 1000.0
	var k: int = ton_i.get(p.peer_id, 3)
	var stoss := exp(-seit * 9.0)
	var c := Vector3(0, 1.0, -0.42)
	var l := c + Vector3(-0.28, 0, 0)
	var r := c + Vector3(0.28, 0, 0)
	if i == ORGEL:  # zwei Schlägel, abwechselnd
		l = c + Vector3(-0.3, 0.12 + (0.24 * stoss if k % 2 == 0 else 0.0), -0.1)
		r = c + Vector3(0.3, 0.12 + (0.24 * stoss if k % 2 == 1 else 0.0), -0.1)
		(alt.get_child(0) as Node3D).position.y = l.y - 1.0
		(alt.get_child(1) as Node3D).position.y = r.y - 1.0
	elif i >= HOLZ_AB:
		var hh: Array = fk.klangholz.haende(i, k, stoss)
		l = hh[0]
		r = hh[1]
	match mini(i, HOLZ_AB):
		HOLZ_AB:
			pass
		0:
			l = c + Vector3(-0.42 + 0.03 * k, 0.16, -0.02)
			r = c + Vector3(0.12, 0.06 - 0.16 * stoss, -0.08)
		1:
			l = c + Vector3(-0.35 + 0.02 * k, 0.24, -0.1)
			r = c + Vector3(0.18 + 0.2 * sin(seit * 7.0) * stoss, 0.2, 0.0)
		2:
			var zug := 0.26 + 0.09 * sin(seit * 6.0) * stoss + (0.05 if k % 2 == 0 else 0.0)
			l = c + Vector3(-zug, 0, 0)
			r = c + Vector3(zug, 0, 0)
			(alt.get_child(0) as Node3D).position.x = -zug + 0.04
			(alt.get_child(1) as Node3D).position.x = zug - 0.04
			(alt.get_child(2) as Node3D).scale.x = (zug - 0.03) / 0.293
		3:
			l = c + Vector3(-0.03, 0.22, -0.1)
			r = c + Vector3(0.03, 0.08 + 0.01 * k, -0.2)
		TROMMEL:
			l = c + Vector3(-0.15, -0.12 + (0.3 * (1.0 - stoss) if k % 2 == 0 else 0.25), -0.05)
			r = c + Vector3(0.15, -0.12 + (0.3 * (1.0 - stoss) if k % 2 == 1 else 0.25), -0.05)
		_:
			l = c + Vector3(-0.3, -0.1, 0)
			r = c + Vector3(0.3, -0.1, 0)
			for q in alt.get_child_count():
				(alt.get_child(q) as Node3D).position.y = 0.06 + (0.16 * stoss if q == k / 2 else 0.0)
	alt.position = Vector3(0, 1.0, -0.42) + p.vorn
	p.arm_zu(p.arm_l, l)
	p.arm_zu(p.arm_r, r)
	return true


func _bild(i: int) -> Node3D:
	var n := Node3D.new()
	n.set_meta("i", i)
	n.position = Vector3(0, 1.0, -0.42)
	if i == ORGEL:
		for x in [-0.3, 0.3]:
			fk.teil(n, "orte180", "Schlaegel", Vector3(x, 0.12, -0.02), 0.0)
		return n
	match mini(i, HOLZ_AB):
		HOLZ_AB:
			fk.klangholz.modell(n, i)
		0:
			fk.teil(n, "spass", "IBanjo", Vector3(0.08, 0, 0), 0.0, 0.85).rotation.z = PI - 0.38
		1:
			var g: Node3D = fk.teil(n, "spass", "IGeige", Vector3(-0.1, 0.24, 0.1), 0.5, 1.0)
			g.rotation.x = 0.08
		2:
			fk.teil(n, "spass", "IAkkoSeite", Vector3(-0.22, 0, 0), PI)
			fk.teil(n, "spass", "IAkkoSeite", Vector3(0.22, 0, 0))
			fk.teil(n, "spass", "IAkkoBalg", Vector3.ZERO)
		3:
			fk.teil(n, "spass", "IFloete", Vector3(0, 0.34, 0.05), 0.0, 1.0).rotation.x = -0.55
		TROMMEL:
			fk.teil(n, "spass", "Trommel", Vector3(0, -0.46, -0.08), 0.0, 0.6)
		_:  # Frosch-Orgel: ein Brett mit vier Fröschen
			for k in 4:
				fk.teil(n, "tiere", "Frosch", Vector3(-0.27 + 0.18 * k, 0.06, 0), 0.0, 0.62 + 0.05 * (3 - k))
			fk.kiste(n, Vector3(0.8, 0.05, 0.26), Vector3(0, 0.03, 0), Color(0.6, 0.4, 0.23))
	return n


## Ich-Sicht: das Instrument unten im Bild, es wippt mit jedem Ton
func _ego_bild() -> void:
	var lp = main.local_player
	var zeigen: bool = ich >= 0 and lp.first_person and lp.cam != null and lp.cam.current
	if ego and is_instance_valid(ego) and (not zeigen or int(ego.get_meta("i")) != ich or ego.get_parent() != lp.cam):
		ego.queue_free()
		ego = null
		if lp.view_pivot and not zeigen:
			lp.view_pivot.visible = lp.first_person
	if not zeigen:
		return
	if ego == null or not is_instance_valid(ego):
		ego = _bild(ich)
		lp.cam.add_child(ego)
	if lp.view_pivot:
		lp.view_pivot.visible = false
	var stoss := exp(-(Time.get_ticks_msec() - int(ton_ms.get(lp.peer_id, -9999))) / 110.0)
	ego.position = Vector3(0, -0.5 - 0.03 * stoss, -0.85)
	ego.rotation.x = 0.35 - 0.05 * stoss


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or ich >= 0:
		return []
	if fk.schaut(node.global_position + Vector3(0, 1.1, 0), 4.6, 0.88):
		return ["stand"]
	if fk.schaut(trichter.global_position + Vector3(0, 1.0, 0), 4.0, 0.9):
		return ["trichter"]
	return []


func prompt(t: Array) -> String:
	return "[E] Instrument aussuchen und spielen" if t[0] == "stand" else "[E] Eure Lieder und Musik beim Hacken"


func use(t: Array) -> void:
	fenster = t[0]
	fk.oeffnen(self, (node if fenster == "stand" else trichter).global_position)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	match fenster:
		"stand":
			main.overlay_title.text = "INSTRUMENTE"
			g.hinweis(body, "Nimm eins und spiel mit der Band. Du kannst auch dein eigenes Lied aufnehmen.")
			var ra: GridContainer = g.raster(body)
			for i in INSTR.size():
				g.kachel(ra, BILDER[i], FARBEN[i], INSTR[i][0], INSTR[i][1], [["Nehmen", true, nehmen.bind(i)]])
		"fertig":
			main.overlay_title.text = "DEIN LIED IST FERTIG"
			var n := ordnen(auf_toene) if not auf_toene.is_empty() else PackedInt32Array()
			var l := {"t": TITEL[titel_i], "i": maxi(ich, 0), "n": Array(n)}
			g.kachel(body, "f_buch", g.GOLD, TITEL[titel_i], "%d Töne auf: %s" % [n.size() / 3, instr_name(l.i)], [["Anderer Name", true, func():
				titel_i = (titel_i + 1) % TITEL.size()
				main._fill_overlay()]], "card_max", -1, true)
			g.kachel(body, "f_buch", g.GOLD, "Behalten?", "Dann kann es die ganze Band spielen.", [["Behalten", n.size() >= 12, func():
				req_speichern.rpc_id(1, titel_i, int(l.i), n)
				if int(l.i) == ORGEL:
					main.draussen.spaet.req.rpc_id(1, 24, "w_lied", -1)
				else:
					main.wish_song(l.t, als_lied(l))
				main.open_overlay("")], ["Wegwerfen", true, func(): main.open_overlay("")]], "card", -1, true)
		_:
			main.overlay_title.text = "EURE LIEDER  %d / %d" % [eigene().size(), MAX_LIEDER]
			if eigene().is_empty():
				g.hinweis(body, "Noch kein eigenes Lied. Nimm am Ständer ein Instrument und nimm eins auf.")
			for l in eigene():
				var d: Dictionary = l
				var key := "e:" + str(d.t)
				var kn := [["Band, spiel das!", not main.band_pause(), func(): main.wish_song(str(d.t), als_lied(d))], _hm_knopf(key)]
				if d.by == fk.ich() or main._my_id() == 1:
					kn.append(["Löschen", true, func(): req_loeschen.rpc_id(1, str(d.t))])
				g.kachel(body, bild(int(d.i)) if int(d.i) < HOLZ_AB or int(d.i) == ORGEL else fk.klangholz.bild(int(d.i)), FARBEN[int(d.i) % 8], str(d.t), "von %s, gespielt auf: %s" % [g.roh(str(d.by)), instr_name(int(d.i))], kn, "card", -1, true)
			g.leiste(body, "Musik beim Hacken")
			g.hinweis(body, "Das Lied läuft, solange du hackst. Machst du Pause, wartet es auf dich.")
			var ra: GridContainer = g.raster(body)
			for so in main.juke.SONGS:
				g.kachel(ra, "mu_trichter", g.GOLD, so.t, "", [_hm_knopf("s:" + str(so.t))])


func _hm_knopf(key: String) -> Array:
	var jetzt := str(main.prog.get("hackmusik", {}).get(fk.ich(), ""))
	return ["Läuft beim Hacken: aus" if key == jetzt else "Beim Hacken", true, func(): req_hackmusik.rpc_id(1, "" if key == jetzt else key)]


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("eigene_lieder")
	main.prog["eigene_lieder"] = []
	var t := []
	for k in 16:
		t.append([NOTEN[[0, 2, 4, 7][k % 4]], 9 + k * 2, 2])
	var n := ordnen(t)
	if n[1] != 1 or n.size() != 48 or not gueltig(0, n) or gueltig(9, n) or gueltig(TROMMEL, n) or gueltig(0, PackedInt32Array([60, 0, 1])) or gueltig(0, PackedInt32Array([60, 9, 1, 60, 3, 1, 60, 4, 1, 60, 5, 1])):
		f.append("campmusik ordnen")
	if not speichern(1, 0, 0, n) or not speichern(1, 0, 1, n) or eigene().size() != 2 or eigene()[1].t == eigene()[0].t or speichern(1, 99, 0, n):
		f.append("campmusik speichern")
	for i in [0, TROMMEL]:
		var nn := n.duplicate()
		if i == TROMMEL:
			for k in 16:
				nn[k * 3] = k % 8
		var l := {"t": "x", "i": i, "n": Array(nn)}
		var s := SATZ.satz(als_lied(l))
		if s.ev.size() < 40 * SATZ.FELD or s.ende < 7000:
			f.append("campmusik Band-Satz %d: %d" % [i, s.ev.size()])
	for k in TAENZER.size():
		if main.lplan.flaeche(tanz_ort(k), "", 0.4) != "":
			f.append("campmusik Tänzer %d steht in %s" % [k, main.lplan.flaeche(tanz_ort(k), "", 0.4)])
	kombo[1] = [12, Time.get_ticks_msec()]
	_sekunde()
	if tanz_n < 5:
		f.append("campmusik Tänzer kommen nicht: %d" % tanz_n)
	kombo.clear()
	_sekunde()
	if alt == null:
		main.prog.erase("eigene_lieder")
	else:
		main.prog["eigene_lieder"] = alt
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var feuer: Vector3 = ma._flat(ma.FIRE_POS)
	ma.shot_posen.append(["m_stand", func():
		ma.day_time = 0.5
		ma._pose(feuer + STAND + Vector3(-1.4, 0, 4.0), feuer + STAND + Vector3(0, 0.9, 0), -0.12)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["m_tanz", func():
		tanz_n = 8
		set_process(true)
		ma.wish_song(ma.juke.SONGS[4].t, ma.juke.text_notes(ma.juke.SONGS[4].n, ma.juke.SONGS[4].bpm))
		kombo[1] = [30, Time.get_ticks_msec() + 60000]
		ma._pose(feuer + Vector3(-3.4, 0.2, -7.5), feuer + TANZ + Vector3(0, 0.8, 0), -0.12)
		await get_tree().create_timer(9.0).timeout])
	ma.shot_posen.append(["m_fenster", func():
		fenster = "stand"
		ma._pose(feuer + STAND + Vector3(0, 0, 3.4), feuer + STAND + Vector3(0, 0.9, 0), -0.1)
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.2).timeout])
	for i in [0, 2, 4, 5]:
		ma.shot_posen.append(["m_spielt%d" % i, func():
			ma.open_overlay("")
			ma._pose(feuer + Vector3(-4, 0, 6), feuer + Vector3(-9, 0, 12), -0.1)
			nehmen(i)
			var lp = ma.local_player
			if lp.first_person:
				lp.toggle_view()
			var c := Camera3D.new()
			ma.add_child(c)
			c.global_position = lp.global_position + lp.model.global_basis * Vector3(0.9, 1.5, -2.6)
			c.look_at(lp.global_position + Vector3(0, 1.0, 0))
			c.make_current()
			ma.ui_root.visible = true
			await get_tree().create_timer(0.8).timeout
			_druck(4, true)
			_druck(4, false)])
	ma.shot_posen.append(["m_trichter", func():
		weglegen()
		if ma.local_player.cam:
			ma.local_player.cam.make_current()
		ma.prog["eigene_lieder"] = [{"t": "Axt-Polka", "by": "Adrian", "i": 0, "n": [60, 0, 1, 64, 2, 1, 67, 4, 1, 72, 6, 2]}]
		fenster = "trichter"
		ma._pose(feuer + TRICHTER + Vector3(-1.4, 0, -3.4), feuer + TRICHTER + Vector3(0, 0.9, 0), -0.1)
		fk.zeig_fenster(self, trichter.global_position)
		await get_tree().create_timer(1.2).timeout])
