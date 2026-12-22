extends Node
## Update 73: Camp wird zum Dorf. Waschbaer Ronny spielt Kontrabass in Fritz' Band (Grundton jedes Akkords),
## Cousine Fine (Faultier) spielt ab Zone 4 Marimba. Baeckerin Berta verkauft Brot direkt am Stand,
## Tukan-Post bringt jeden Tag einen Brief, der Laternen-Opa zuendet abends die Lampen an.
## Abends am Feuer: Mitsingen im Takt. Bei Fritz: Duett (Noten fliegen zu dir, [E] im richtigen Moment).
## Jede zweite Nacht: Laternen-Nachtmarkt auf dem Festplatz, Waren liegen auf den Tischen, [E] kauft direkt.

var main: Node
var headless := false

const GLB := "res://models/dorf.glb"  # art/dorf.py
const JUKE := preload("res://jukebox.gd")
const LP := preload("res://lagerplan.gd")
const RONNY := Vector3(9.0, 0, 274.4)
const FINE := Vector3(9.8, 0, 267.4)
const FINE_ZONE := 4
const BROT_POS := Vector3(LP.PLAN.Brot[0], 0, LP.PLAN.Brot[1])
const POST_POS := Vector3(LP.PLAN.Post[0], 0, LP.PLAN.Post[1])
var LAMPEN: Array = preload("res://campwege.gd").platz_laternen()  # dieselben Laternen wie am Platz, keine eigenen daneben
const FINE_ARM := 0.77  # waagrechter Abstand Schulter -> Schlegelkopf (art/faultier.py)
const MARKT := [Vector3(-11, 0, 6), Vector3(11, 0, 6), Vector3(0, 0, -13)]  # relativ zum Festplatz
const WAREN := [["tee", "WareTee", "Nachtmarkt-Tee: +8 % Schaden, 5 Min", 3.0], ["staub", "WareStaub", "Sternstaub: 1 Tempel-Juwel", 40.0], ["kiste", "WareKiste", "Wunder-Kiste: Überraschung!", 10.0]]
const BUFF := {"brot": 1.06, "tee": 1.08, "laune": 1.08, "duett": 1.1, "karte": 1.15}  # karte: Glueckskarte (gaensehaut.gd)
const FENSTER := 150
const BRIEFE := ["Liebe Grüße von Oma Faultier! Iss genug Bananen.", "Händler Mo schreibt: \"Ich komme bald wieder, mein Freund!\"",
	"Gnom Gustav: \"Fang mich doch!\" (Er hat Geld in den Umschlag gelegt.)", "Brief vom Mega-Baum: \"...\" (Er ist nicht sehr gesprächig.)",
	"Zwerg Bruni: \"Glück auf! Hier ein bisschen Erz-Geld.\"", "Fiete vom Insel-Dorf: \"Die Fische beißen! Komm mal vorbei.\"",
	"Lumi: \"Ich bin so stolz auf dich!\"", "Ronny: \"Danke fürs Zuhören! Bass ist Leben.\""]

var ronny: Node3D
var ronny_arm: MeshInstance3D
var bass_n: Node3D
var fine: Node3D
var fine_fz: Node3D
var schlegel: Array = []
var berta: MeshInstance3D
var brote: Array = []
var post_tukan: Label3D
var opa: Node3D
var lampen: Array = []
var markt: Array = []
var pl_bass: Array = []
var pl_mar: Array = []
var arm_hit := 0.0
var mal_hit := [0.0, 0.0]
var mal_x := [0.0, 0.0]
var mal_h := 0

# Mitsingen / Duett (nur lokal, am Ende ein Lohn vom Host)
var modus := ""
var m_hits := 0
var m_noten: Array = []   # [zeit_ms (juke-Zeit), note, 0 offen / 1 getroffen / 2 verpasst]
var hud: Label


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	if headless:
		if "--u109check" in OS.get_cmdline_user_args():
			_band()  # Pruef-Lauf: die Buehne mit allen Musikern mitpruefen (nichts darf ineinander stecken)
			_spot_bauen()
		return
	_klaenge()
	_band()
	_dorf()
	_markt()
	_spot_bauen()
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03))
	hud.add_theme_constant_override("outline_size", 8)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 160
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.visible = false  # kommt erst in starte() an ui_root (beim Start gibt es das noch nicht)


func _part(parent: Node, pn: String, pos: Vector3, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, pn)
	mi.position = pos
	mi.rotation.y = rot
	parent.add_child(mi)
	return mi


func _schau(n: Node3D, ziel: Vector3) -> void:
	var d: Vector3 = ziel - n.position
	n.rotation.y = atan2(-d.x, -d.z)  # Gesicht (-Z) zum Ziel


# ---------------------------------------------------------------- Klaenge

func _klaenge() -> void:
	var rate := 22050
	# Kontrabass: zwei Samples (A1 und A2), damit kein Ton mehr als eine halbe Oktave hochgezogen wird
	# (vorher ein A1 bis Faktor 2,8: Korpus und Finger wanderten mit, der Ton quaekte)
	main.sfx["kontrabass"] = main._wav(_bass_wav(55.0, rate), rate)
	main.sfx["kontrabass2"] = main._wav(_bass_wav(110.0, rate), rate)
	# Marimba C5: Grundton + Obertoene bei 3.9x und 9.2x (Holzplatte), kurzer Schlegel-Knack
	var n := int(rate * 1.1)
	var m := PackedFloat32Array()
	m.resize(n)
	for i in n:
		var t := float(i) / rate
		var f := 523.25
		m[i] = (sin(TAU * f * t) * exp(-t * 4.5) + sin(TAU * f * 3.93 * t) * exp(-t * 18.0) * 0.3
			+ sin(TAU * f * 9.2 * t) * exp(-t * 60.0) * 0.12 + randf_range(-1, 1) * exp(-t * 400.0) * 0.1) * (1.0 - exp(-t * 900.0)) * 0.4
	main.sfx["marimba"] = main._wav(m, rate)


## Gezupfte Saite mit Grundton f0: Obertoene klingen schneller ab, weicher Finger-Anschlag, Holz-Bauch (fest bei 98 Hz)
static func _bass_wav(f0: float, rate: int) -> PackedFloat32Array:
	var n := int(rate * 1.6)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in n:
		var t := float(i) / rate
		var f := f0 * (1.0 + 0.006 * exp(-t * 25.0))  # Saite zieht beim Anschlag kurz hoch (nur 10 Cent, 40 ms)
		var v := 0.0
		for k in range(1, 8):
			ph[k - 1] += TAU * f * k * (1.0 + 0.0002 * k * k) / rate  # leichte Saiten-Steifigkeit (7. Oberton +17 Cent statt +67)
			v += sin(ph[k - 1]) * pow(k, -1.2) * exp(-t * (1.4 + 1.1 * k))
		var bauch := sin(TAU * 98.0 * t) * exp(-t * 9.0) * 0.12
		var finger := sin(TAU * 38.0 * t) * exp(-t * 35.0) * 0.5 + randf_range(-1, 1) * exp(-t * 180.0) * 0.12
		s[i] = (v * (1.0 - exp(-t * 300.0)) + bauch + finger) * 0.42
	return s


func _pool(parent: Node3D, out: Array) -> void:
	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 10.0
		p.max_distance = 120.0
		p.max_db = 0.0  # nah dran nicht lauter als 0 dB
		p.bus = JUKE.band_bus()  # main.juke gibt es hier noch nicht
		p.position = Vector3(0, 1.0, 0)
		parent.add_child(p)
		out.append(p)


func _spiel(pls: Array, snd: String, pitch: float, vol: float) -> void:
	if pls.is_empty() or not main.sfx.has(snd) or float(main.cfg.sfx) <= 0.0:
		return
	var p: AudioStreamPlayer3D = pls[0]
	for q in pls:
		if not q.playing:
			p = q
			break
	p.stream = main.sfx[snd]
	while pitch > 4.0:  # ausserhalb des Bereichs: Oktave verschieben statt klemmen (Klemmen = falscher Ton)
		pitch *= 0.5
	while pitch < 0.25:
		pitch *= 2.0
	p.pitch_scale = pitch
	p.volume_db = vol + linear_to_db(float(main.cfg.sfx) / 100.0)
	p.play()


## MIDI-Note des Basstons zum Akkord-Grundton (E1 bis D#2, der Kontrabass-Bereich)
static func bass_note(root: int) -> int:
	return 28 + posmod(root - 4, 12)


## Wird aus main._bongo_step jedes Achtel aufgerufen (nur wenn Fritz spielt und man nah ist)
func bass_step(step: int) -> void:
	if ronny == null:
		return
	var s := step % 8
	var bar := step / 8
	var r := bass_note(int(main.band_t.root))
	var ton := -1
	var vol := -12.0  # Update: Bass 6 dB leiser, er war lauter als Fritz
	match s:
		0:
			ton = r
			vol = -9.0
		3:
			ton = r + 7
			vol = -15.0
		4:
			ton = r + 12 if bar % 2 == 0 else r + 7
			vol = -14.0
		6:
			ton = r + 7 if bar % 2 == 0 else r + 10
			vol = -13.0
		7:
			if randf() < 0.4:
				ton = r + 12
				vol = -21.0
	if ton >= 0 and spielt("ronny"):
		# gleichstufig: Faktor 2^(Halbtoene/12) vom naechsten Sample (A1 = MIDI 33, A2 = MIDI 45)
		var hoch := ton >= 40
		_spiel(pl_bass, "kontrabass2" if hoch else "kontrabass", pow(2.0, (ton - (45 if hoch else 33)) / 12.0), vol)
		arm_hit = 0.16
	if fine and fine.visible and spielt("fine") and s in [0, 2, 3, 5, 6]:
		var iv: int = {0: 0, 2: 7, 3: 12, 5: 7, 6: 14}[s]
		if bar % 4 == 3:
			iv += 5 if s >= 5 else 0
		var mn := 60 + int(main.band_t.root) + iv
		_spiel(pl_mar, "marimba", pow(2.0, (mn - 72) / 12.0), -15.0 if s == 0 else -18.0)
		mal_h = 1 - mal_h
		mal_hit[mal_h] = 0.15
		mal_x[mal_h] = clampf(-0.6 + (iv % 12) * 0.1, -0.6, 0.6)


# ---------------------------------------------------------------- Band

func _band() -> void:
	anker = Node3D.new()
	anker.name = "BuehnenAnker"
	anker.position = main.FIRE_POS
	main.add_child(anker)
	_bogen.call_deferred()  # main.funktionen gibt es erst nach dorf
	ronny = Node3D.new()
	ronny.position = RONNY
	_schau(ronny, main.FIRE_POS)
	main.add_child(ronny)
	_part(ronny, "Waschbaer", Vector3.ZERO)
	ronny_arm = _part(ronny, "WArm", main.glb_pos(GLB, "WArm"))
	bass_n = Node3D.new()
	bass_n.position = Vector3(0.3, 0, -0.44)  # Figuren-Baukasten: echte Größe (1.9 m), Lage wie BASS_ORT/BASS_ROT in art/dorf.py
	bass_n.rotation = Vector3(0.1, 0, 0.32)
	ronny.add_child(bass_n)
	_part(bass_n, "Kontrabass", Vector3.ZERO)
	main._label("Ronny", Vector3(0, 2.6, 0), ronny, 30).visibility_range_end = 25.0
	_pool(ronny, pl_bass)
	fine = Node3D.new()
	fine.position = FINE
	_schau(fine, main.FIRE_POS)
	main.add_child(fine)
	_part(fine, "Marimba", Vector3(0, 0, -0.75))
	fine_fz = Node3D.new()
	fine_fz.scale = Vector3.ONE * 1.05
	fine_fz.position = Vector3(0, 0.15, 0.1)
	fine.add_child(fine_fz)
	for pn in ["FineKoerper", "FineKopf", "FineArmL", "FineArmR"]:  # Figuren-Baukasten: eigene Figur, Schlegel in den Händen
		var mm := MeshInstance3D.new()
		mm.mesh = main.glb_mesh("res://models/faultier.glb", pn)
		mm.position = main.glb_pos("res://models/faultier.glb", pn)
		mm.name = pn
		fine_fz.add_child(mm)
		if pn.begins_with("FineArm"):
			schlegel.append(mm)
	main._label("Cousine Fine", Vector3(0, 2.4, 0), fine, 30).visibility_range_end = 25.0
	_pool(fine, pl_mar)


# ---------------------------------------------------------------- Dorf: Baeckerin, Post, Laternen-Opa

func _dorf() -> void:
	var st := Node3D.new()
	st.name = "Brot"
	st.position = BROT_POS
	st.rotation.y = LP.dreh("Brot")
	main.add_child(st)
	main._part(st, main.glb_mesh("res://models/handel.glb", "Brotstand"), null, Vector3.ZERO)  # Update 149: art/handel.py
	berta = _part(st, "Baeckerin", Vector3(0, 0, 0.85), PI)
	berta.rotation.y = 0.0
	for k in 5:
		brote.append(_part(st, "Brot", Vector3(-0.7 + k * 0.35, 0.96, -0.05), randf_range(-0.3, 0.3)))
	main._label("Berthas Brot", Vector3(0, 2.9, 0), st, 34).visibility_range_end = 30.0
	var bf := Node3D.new()
	bf.name = "Post"
	bf.position = POST_POS
	_schau(bf, main.FIRE_POS)
	main.add_child(bf)
	main._part(bf, main.glb_mesh("res://models/platz.glb", "Briefkasten"), null, Vector3.ZERO)  # Update 149: art/platz.py
	post_tukan = main._label("✉", Vector3(0, 2.2, 0), bf, 64)
	post_tukan.modulate = Color(1, 0.9, 0.4)
	opa = Node3D.new()
	main.add_child(opa)
	_part(opa, "Lampenopa", Vector3.ZERO)
	var ol := OmniLight3D.new()
	ol.position = Vector3(0.3, 2.3, 0.1)
	ol.light_color = Color(1, 0.75, 0.4)
	ol.omni_range = 7.0
	ol.light_energy = 1.2
	opa.add_child(ol)
	opa.set_meta("licht", ol)
	for p in LAMPEN:
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 1.4, 0)
		l.light_color = Color(1, 0.72, 0.38)
		l.omni_range = 8.0
		l.light_energy = 0.0
		main.add_child(l)
		lampen.append(l)


func _markt() -> void:
	for k in MARKT.size():
		var n := Node3D.new()
		n.position = main.feste.FEST + MARKT[k]
		_schau(n, main.feste.FEST)
		n.visible = false
		main.add_child(n)
		_part(n, "Marktstand", Vector3.ZERO)
		_part(n, "WaschbaerStand", Vector3(0, 0, 0.75), PI).rotation.y = 0.0
		var w: Array = WAREN[k]
		for j in 4:
			_part(n, str(w[1]), Vector3(-0.55 + j * 0.37, 0.9, -0.05), randf_range(-0.5, 0.5))
		main._label(["Tee", "Sternstaub", "Wunder-Kisten"][k], Vector3(0, 2.7, 0), n, 34).visibility_range_end = 30.0
		var l := OmniLight3D.new()
		l.position = Vector3(0.78, 2.0, 0.25)
		l.light_color = [Color(0.6, 1, 0.7), Color(0.7, 0.8, 1.0), Color(1, 0.75, 0.4)][k]
		l.omni_range = 9.0
		n.add_child(l)
		markt.append(n)


func markt_offen() -> bool:
	return main.is_night() and int(main.prog.get("naechte", 0)) % 2 == 0


func brief_da() -> bool:
	var me: String = main._pname(multiplayer.get_unique_id()) if main.local_player else ""
	return int(main.prog.get("brief", {}).get(me, -1)) != _tag()


func _tag() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


# ---------------------------------------------------------------- jedes Bild

func _process(delta: float) -> void:
	if headless and ronny and main.in_game:
		_buehne_tick()  # Pruef-Lauf (--u109check): Musiker auf ihre Plaetze
	if headless or main == null or not main.in_game or ronny == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var spielt: bool = main.juke != null and main.juke.playing
	arm_hit = maxf(0.0, arm_hit - delta)
	ronny_arm.rotation.x = 0.14 if arm_hit > 0.08 else (-0.05 if arm_hit > 0.0 else 0.0)  # Arm liegt schon an den Saiten, nur kurz zupfen
	var r_an: bool = spielt and spielt("ronny")
	ronny.get_child(0).position.y = absf(sin(t * PI * 1000.0 / maxf(150.0, main.juke.beat_ms))) * 0.05 if r_an else 0.0
	bass_n.rotation.z = 0.32 + (sin(t * 3.0) * 0.02 if r_an else 0.0)
	_buehne_tick()
	_buehne_anim(delta)
	if fine.visible:
		for k in 2:
			mal_hit[k] = maxf(0.0, mal_hit[k] - delta)
			# Arm dreht um die Schulter: Gieren führt den Schlegelkopf zur Platte, Nicken hebt ihn zwischen den Schlägen
			var arm: MeshInstance3D = schlegel[k]
			var dx: float = (mal_x[k] + (0.08 if k == 1 else -0.08)) / fine_fz.scale.x - (0.2 if k == 1 else -0.2)
			var gier: float = -asin(clampf(dx / FINE_ARM, -0.8, 0.8))
			var ziel := Vector3(0.0 if mal_hit[k] > 0.07 else 0.28, gier, 0.0)
			arm.rotation = arm.rotation.lerp(ziel, minf(1.0, delta * 25.0))
		fine_fz.get_node("FineKopf").rotation.z = sin(t * (4.0 if spielt and spielt("fine") else 1.2)) * 0.2
	berta.rotation.y = sin(t * 0.7) * 0.3
	post_tukan.visible = brief_da()
	post_tukan.position.y = 2.2 + sin(t * 3.0) * 0.12
	_opa_tick(t)
	var offen := markt_offen()
	for n in markt:
		n.visible = offen
	_spot_tick(delta)
	_modus_tick()


## Laternen-Opa: abends (0.72-0.86) geht er von Lampe zu Lampe und zuendet sie an. Nachts brennen alle.
func _opa_tick(t: float) -> void:
	var d: float = main.day_time
	var gang := clampf((d - 0.72) / 0.14, 0.0, 1.0)
	var an := 0
	if d >= 0.86 or d < 0.24:
		an = LAMPEN.size()
	elif d >= 0.72:
		an = int(gang * LAMPEN.size())
	for k in lampen.size():
		var l: OmniLight3D = lampen[k]
		l.light_energy = lerpf(l.light_energy, (1.3 + sin(t * 7.0 + k) * 0.08) if k < an else 0.0, 0.08)
	var ziel := BROT_POS + Vector3(-1.4, 0, -3.5)  # vor der Markthalle, neben dem Eingang zu Berta
	if d >= 0.72 and d < 0.86:
		var f := gang * LAMPEN.size()
		var k := mini(int(f), LAMPEN.size() - 1)
		var von: Vector3 = ziel if k == 0 else LAMPEN[k - 1] + Vector3(0.8, 0, 0.8)
		ziel = von.lerp(LAMPEN[k] + Vector3(0.8, 0, 0.8), clampf((f - k) * 1.4, 0.0, 1.0))
	var alt := opa.position
	opa.position = ziel
	if alt.distance_to(ziel) > 0.001:
		_schau(opa, ziel + (ziel - alt) * 10.0)
		opa.get_child(0).position.y = absf(sin(t * 8.0)) * 0.05
	(opa.get_meta("licht") as OmniLight3D).visible = main.day_time > 0.68 or main.day_time < 0.26


# ---------------------------------------------------------------- [E] in der Welt

func target(pos: Vector3) -> Array:
	if modus != "":
		return ["dorf", "takt"]  # waehrend des Spiels macht [E] nichts anderes
	var pp := Vector2(pos.x, pos.z)
	if pp.distance_to(Vector2(BROT_POS.x, BROT_POS.z)) < 3.2:
		return ["dorf", "brot"]
	if pp.distance_to(Vector2(POST_POS.x, POST_POS.z)) < 2.2:
		return ["dorf", "post"]
	if markt_offen():
		for k in MARKT.size():
			var mp: Vector3 = main.feste.FEST + MARKT[k]
			if pp.distance_to(Vector2(mp.x, mp.z)) < 2.8:
				return ["dorf", "markt", k]
	var sp := spot_pos()
	if spot and spot.visible and pp.distance_to(Vector2(sp.x, sp.z)) < 1.8:
		return ["dorf", "spielen"]
	var mk := _blick_musiker()
	if mk != "":
		return ["dorf", "musiker", mk]
	return []


func _feuer_abend() -> bool:
	return main.juke != null and main.juke.playing and (main.day_time > 0.74 or main.day_time < 0.22)


func preis(f: float) -> float:
	return f * main.zone_value(main.unlocked_zone) * main.mill_mult()


func prompt(t: Array) -> String:
	match str(t[1]):
		"takt":
			return ""
		"brot":
			return "[E] Brot von Berta kaufen: +6 %% Schaden, 6 Min (%s)" % main.fmt(preis(2.0))
		"post":
			return "[E] Brief abholen! Der Tukan hat Post." if brief_da() else "Briefkasten: heute schon geleert. Morgen kommt neue Post."
		"markt":
			var w: Array = WAREN[int(t[2])]
			return "[E] %s (%s)" % [w[2], main.fmt(preis(float(w[3])))]
		"spielen":
			return "[E] Mit der Band mitspielen! Noten fallen, [Linksklick] im Takt"
		"musiker":
			var k := str(t[2])
			return ("[E] %s: Pause machen" if spielt(k) else "[E] %s: wieder mitspielen") % KURZ[k]
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"takt":
			pass
		"brot":
			req_brot.rpc_id(1)
		"post":
			if brief_da():
				req_brief.rpc_id(1)
		"markt":
			req_markt.rpc_id(1, int(t[2]))
		"spielen":
			starte()
		"musiker":
			req_band.rpc_id(1, str(t[2]), "an_aus")


# ---------------------------------------------------------------- Host

func _buff(s: int, b: String, sek: float) -> void:
	main.buffs[s] = main.buffs.get(s, {})
	main.buffs[s][b] = Time.get_ticks_msec() / 1000.0 + sek
	main._send_inv(s)


func dmg_mult(peer: int) -> float:
	var m := 1.0
	for b in BUFF:
		if main._srv_buff(peer, b):
			m *= float(BUFF[b])
	return m * (main.funktionen.dmg_mult(peer) if main.funktionen else 1.0)  # Update 125: Taverne, Baumhaus


@rpc("any_peer", "call_local", "reliable")
func req_brot() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p := preis(2.0)
	if main.money < p:
		main._tell(s, "Berta: \"Ein Brot kostet %s, Schatz.\"" % main.fmt(p))
		return
	main.money -= p
	_buff(s, "brot", 360.0)
	main._tell(s, "Berta: \"Frisch aus dem Ofen!\"  +6 % Schaden für 6 Minuten.")
	brot_fx.rpc()


@rpc("authority", "call_local", "reliable")
func brot_fx() -> void:
	if headless or brote.is_empty():
		return
	var b: MeshInstance3D = brote[randi() % brote.size()]
	b.visible = false
	main.play_sfx("buy", BROT_POS + Vector3(0, 1, 0))
	get_tree().create_timer(20.0).timeout.connect(func(): b.visible = true)


@rpc("any_peer", "call_local", "reliable")
func req_brief() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var br: Dictionary = main.prog.get("brief", {})
	if int(br.get(who, -1)) == _tag():
		return
	br[who] = _tag()
	main.prog["brief"] = br
	var txt: String = BRIEFE[randi() % BRIEFE.size()]
	if randf() < 0.15:
		main._give(s, "juwel", 1)
		txt += "  (Im Umschlag: 1 Tempel-Juwel!)"
	else:
		var g := preis(30.0)
		main.money += g
		txt += "  (Im Umschlag: %s)" % main.fmt(g)
	main._tell(s, "POST: " + txt)
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_markt(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= WAREN.size() or not markt_offen():
		return
	var s: int = main._sender()
	var p := preis(float(WAREN[k][3]))
	if main.money < p:
		main._tell(s, "Zu teuer! Du brauchst %s." % main.fmt(p))
		return
	main.money -= p
	match k:
		0:
			_buff(s, "tee", 300.0)
			main._tell(s, "Warmer Nachtmarkt-Tee: +8 % Schaden für 5 Minuten.")
		1:
			main._give(s, "juwel", 1)
			main._tell(s, "Sternstaub funkelt... und wird zu einem Tempel-Juwel!")
		2:
			var r := randf()
			if r < 0.5:
				var g := preis(randf_range(12.0, 30.0))
				main.money += g
				main._tell(s, "Wunder-Kiste: %s Geld!" % main.fmt(g))
			else:
				var it: String = ["goldfisch", "trank_kraft", "trank_glueck", "feuerwerk"][randi() % 4]
				main._give(s, it, 1)
				main._tell(s, "Wunder-Kiste: 1 x %s!" % main.ITEMS[it].name)


@rpc("any_peer", "call_local", "reliable")
func req_lohn(hits: int, n: int, kombo: int) -> void:
	if not multiplayer.is_server() or n < 8 or n > SPIEL_N or hits > n or hits * 10 < n * 6:
		return
	var s: int = main._sender()
	_buff(s, "duett", 240.0)
	var txt := "%s spielt mit der Band! (%d/%d Noten, beste Kombo %d)  +10 %% Schaden für 4 Minuten." % [main._pname(s), hits, n, kombo]
	if hits * 100 >= n * 85:
		_buff(s, "laune", 300.0)
		txt += "  Fast fehlerfrei: dazu Lagerfeuer-Laune +8 %!"
	main._send_team(0, txt)


# ---------------------------------------------------------------- Update 78: Mitspielen (Adrian: "wie man da mitmacht gefaellt mir nicht", "soll nichts untergehen")
# Vorne an der Buehne leuchtet ein Platz, sobald die Band spielt. [E] dort: du bekommst ein Instrument in die Hand,
# unten faellt eine Notenbahn (wie Guitar Hero) und du spielst die Melodie mit Linksklick. Lumi weist darauf hin.

const SPIEL_N := 32
const LANE_LEAD := 1900.0  # so lange faellt eine Note durch die Bahn (ms)
const PERFEKT := 70
const LANE_W := 300.0
const LANE_H := 430.0
const FARBEN := [Color(1.0, 0.45, 0.35), Color(1.0, 0.82, 0.3), Color(0.45, 0.85, 0.5), Color(0.45, 0.7, 1.0)]
var spot: Node3D
var spot_disc: MeshInstance3D
var lane: Control
var instr: MeshInstance3D
var m_combo := 0
var m_best := 0
var m_perf := 0
var m_fb := ""
var m_fb_t := 0.0
var m_flash := 0.0
var war_an := false  # Lumi hat in diesem Spiel schon auf den Platz gezeigt
var shot_now := -1  # nur fuer Bilder
var spielzeit := 0.0


func spot_pos() -> Vector3:
	return anker_xf() * (Vector3(cos(0.45), 0, sin(0.45)) * 3.7)  # vor der Buehne, zwischen zwei Sitzstaemmen


func _spot_bauen() -> void:
	spot = Node3D.new()
	(anker if anker else main).add_child(spot)  # zieht mit der Buehne um
	spot.global_position = spot_pos() + Vector3(0, 0.08, 0)  # Update 109: Scheibe über dem Pflaster (oben 0.065)
	spot_disc = MeshInstance3D.new()
	spot_disc.mesh = main._cyl(0.75, 0.75, 0.1, 24)  # oben 0.13: über den Band-Podesten (0.12), sonst flimmert es
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(1, 0.8, 0.3, 0.75)
	spot_disc.material_override = mt
	spot.add_child(spot_disc)
	var strahl := MeshInstance3D.new()
	strahl.mesh = main._cyl(0.6, 0.75, 3.2, 16)
	var ms := StandardMaterial3D.new()
	ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ms.cull_mode = BaseMaterial3D.CULL_DISABLED
	ms.albedo_color = Color(1, 0.85, 0.4, 0.12)
	strahl.material_override = ms
	strahl.position.y = 1.6
	strahl.set_meta("darf_rein", true)  # Lichtkegel, kein Ding (--u109check)
	spot.add_child(strahl)
	var lb: Label3D = main._label("♪ MITSPIELEN ♪\n[E]", Vector3(0, 3.0, 0), spot, 44)
	lb.modulate = Color(1, 0.85, 0.35)
	lb.visibility_range_end = 40.0
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.4)
	l.omni_range = 4.0
	l.light_energy = 1.5
	l.position.y = 1.0
	spot.add_child(l)
	spot.visible = false
	lane = Control.new()
	lane.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lane.offset_left = -LANE_W * 0.5
	lane.offset_right = LANE_W * 0.5
	lane.offset_top = -LANE_H - 110.0
	lane.offset_bottom = -110.0
	lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.draw.connect(_lane_draw)
	lane.visible = false


func _spot_tick(delta: float) -> void:
	var an: bool = main.juke != null and main.juke.playing and not main.band_pause()
	spot.visible = an and modus == ""
	if spot.visible:
		var t := Time.get_ticks_msec() * 0.001
		var sc := 1.0 + sin(t * TAU * 1000.0 / maxf(150.0, main.juke.beat_ms)) * 0.08
		spot_disc.scale = Vector3(sc, 1, sc)
	# die ersten Male zeigt Lumi den Platz, wenn man in die Naehe der Buehne kommt (einmal pro Spielstart)
	spielzeit += delta
	if an and spot.visible and not war_an and spielzeit > 40.0 and main.tutor and main.tutor.fertig() and main.local_player and main.local_player.global_position.distance_to(spot_pos()) < 14.0:
		var n := int(main.cfg.get("mitspiel_hinweis", 0))
		if n < 3:
			war_an = true
			main.cfg["mitspiel_hinweis"] = n + 1
			main._save_settings()
			main.lumi_say("Die Band spielt!  Siehst du den leuchtenden Platz vorne an der Bühne?  Stell dich drauf, drück [E] und spiel mit [Linksklick] mit!")
	if modus != "":
		m_fb_t = maxf(0.0, m_fb_t - delta) if shot_now < 0 else 0.5
		m_flash = maxf(0.0, m_flash - delta * 4.0)
		lane.queue_redraw()


func starte(_art := "") -> void:
	if main.juke == null or not main.juke.playing:
		main.notify_local("Fritz spielt gerade nicht. Wünsch dir ein Lied!")
		return
	m_noten.clear()
	var now: int = Time.get_ticks_msec() - main.juke.start_ms
	var nt: PackedInt32Array = main.juke.notes
	var last := -9999
	var i := 0
	while i * 3 + 2 < nt.size() and m_noten.size() < SPIEL_N:
		var n := nt[i * 3]
		var st := nt[i * 3 + 1]
		if n < main.juke.ACC and st > now + int(LANE_LEAD) and st - last >= 280:
			m_noten.append([st, n, 0])  # 0 offen, 1 getroffen, 2 verpasst
			last = st
		i += 1
	if m_noten.size() < 8:
		main.notify_local("Das Lied ist fast vorbei. Versuch es beim nächsten Lied!")
		m_noten.clear()
		return
	modus = "spielen"
	m_hits = 0
	m_combo = 0
	m_best = 0
	m_perf = 0
	m_fb = ""
	if lane.get_parent() == null:
		main.ui_root.add_child(lane)
	lane.visible = true
	if hud.get_parent() == null:
		main.ui_root.add_child(hud)
	hud.visible = true
	if main.local_player and instr == null:  # Instrument in die Hand
		instr = MeshInstance3D.new()
		instr.mesh = main.glb_mesh(GLB, "Kontrabass")
		instr.scale = Vector3.ONE * 0.42
		instr.position = Vector3(0.1, 0.55, -0.32)
		instr.rotation = Vector3(0.2, 0, -0.9)
		main.local_player.add_child(instr)
	main.play_sfx("ping")


func _modus_tick() -> void:
	if modus == "" or shot_now >= 0:
		return
	var juke = main.juke
	if not juke.playing or main.local_player == null or main.local_player.global_position.distance_to(spot_pos()) > 16.0:
		_ende()
		return
	var now: int = Time.get_ticks_msec() - juke.start_ms
	for e in m_noten:
		if int(e[2]) == 0 and now - int(e[0]) > FENSTER:
			e[2] = 2
			m_combo = 0
			_fb("Daneben")
	hud.text = "Mitspielen mit der Band:  %d / %d   Kombo x%d" % [m_hits, m_noten.size(), m_combo]
	if now > int(m_noten[m_noten.size() - 1][0]) + FENSTER + 400:
		_ende()


func _fb(t: String) -> void:
	m_fb = t
	m_fb_t = 0.6


func _input(ev: InputEvent) -> void:
	if modus == "" or headless:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_treffer()
		get_viewport().set_input_as_handled()


func _treffer() -> void:
	var now: int = Time.get_ticks_msec() - main.juke.start_ms
	var best := -1
	var bd := FENSTER + 1
	for i in m_noten.size():
		var e: Array = m_noten[i]
		if int(e[2]) != 0:
			continue
		var d := absi(int(e[0]) - now)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		main.play_sfx("klack", null, -10.0, 0.8)
		m_combo = 0
		_fb("Zu früh!")
		return
	var e: Array = m_noten[best]
	e[2] = 1
	m_hits += 1
	m_combo += 1
	m_best = maxi(m_best, m_combo)
	m_flash = 1.0
	if bd <= PERFEKT:
		m_perf += 1
		_fb("PERFEKT!" if m_combo < 10 else "PERFEKT!  x%d" % m_combo)
	else:
		_fb("Gut!")
	main.juke._pluck(clampi(int(e[1]) + 12, 36, 88))
	arm_hit = 0.12


func _lane_draw() -> void:
	if modus == "":
		return
	var w := LANE_W
	var h := LANE_H
	var hit_y := h - 56.0
	lane.draw_rect(Rect2(0, 0, w, h), Color(0.16, 0.09, 0.04, 0.6))
	for k in 4:
		var x := 30.0 + k * (w - 60.0) / 3.0
		lane.draw_line(Vector2(x, 0), Vector2(x, h), Color(1, 0.85, 0.5, 0.12), 2.0)
	lane.draw_line(Vector2(8, hit_y), Vector2(w - 8, hit_y), Color(1, 0.85, 0.35, 0.6 + 0.4 * m_flash), 4.0 + 6.0 * m_flash)
	var now: int = Time.get_ticks_msec() - main.juke.start_ms if shot_now < 0 else shot_now
	for e in m_noten:
		var dt := float(int(e[0]) - now)
		if dt > LANE_LEAD or int(e[2]) == 1 or dt < -400.0:
			continue
		var col := posmod(int(e[1]), 4)
		var x := 30.0 + col * (w - 60.0) / 3.0
		var y := hit_y - dt / LANE_LEAD * hit_y
		var c: Color = FARBEN[col] if int(e[2]) == 0 else Color(0.5, 0.45, 0.4, 0.5)
		lane.draw_circle(Vector2(x, y), 17.0, Color(0, 0, 0, 0.35))
		lane.draw_circle(Vector2(x, y), 15.0, c)
		lane.draw_circle(Vector2(x - 4, y - 5), 4.0, Color(1, 1, 1, 0.5))
	var f := lane.get_theme_default_font()
	lane.draw_string(f, Vector2(0, h - 14.0), tr("Linksklick, wenn die Note die Linie trifft"), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(1, 0.92, 0.75))
	if m_fb_t > 0.0:
		var fc := Color(1, 0.85, 0.3) if m_fb.begins_with("PERFEKT") else (Color(0.6, 1, 0.6) if m_fb == "Gut!" else Color(1, 0.5, 0.4))
		fc.a = minf(1.0, m_fb_t * 3.0)
		lane.draw_string(f, Vector2(0, hit_y - 40.0 - (0.6 - m_fb_t) * 40.0), tr(m_fb), HORIZONTAL_ALIGNMENT_CENTER, w, 34, fc)


func _ende() -> void:
	if modus == "":
		return
	var hits := m_hits
	var n := m_noten.size()
	modus = ""
	hud.visible = false
	lane.visible = false
	if instr:
		instr.queue_free()
		instr = null
	m_noten.clear()
	if hits * 10 >= n * 6:
		req_lohn.rpc_id(1, hits, n, m_best)
	else:
		main.notify_local("%d von %d Noten getroffen. Fast! Stell dich nochmal auf den Platz." % [hits, n])


# ---------------------------------------------------------------- Update 75: Buehne (Adrian: "Band besser sortiert, einstellen wer spielt und wo")
# Alle Musiker stehen im Halbkreis oestlich vom Lagerfeuer auf Holz-Podesten und schauen zum Feuer.
# prog.band_reihe = Reihenfolge der Plaetze, prog.band_aus = wer Pause macht (Fritz spielt immer).
# Neu: Abstaende nach echter Breite der Figuren (vorher fester Winkel: Fritz und Fine steckten im Nachbarn),
# Rhythmus-Gruppe (Bongo, Ronny) nebeneinander, Fritz in der Mitte. Wer Pause macht, bleibt sichtbar und lehnt sich zurueck.
# [E] auf einen Musiker schauen: er hoert auf oder spielt wieder (mit Verbeugung bzw. Hopser).

const REIHE := ["tiki", "rosi", "fine", "fritz", "bongo", "ronny", "quaki"]
const NAMEN := {"fine": "Cousine Fine (Marimba)", "bongo": "Affe Bongo (Trommeln)", "fritz": "Faultier Fritz (Gitarre)", "ronny": "Waschbär Ronny (Kontrabass)",
	"tiki": "Tukan Tiki (Flöte)", "quaki": "Frosch Quaki (Rasseln)", "rosi": "Papagei Rosi (Gesang)"}
const KURZ := {"fine": "Fine", "bongo": "Bongo", "fritz": "Fritz", "ronny": "Ronny", "tiki": "Tiki", "quaki": "Quaki", "rosi": "Rosi"}
## halbe Breite der Figur mit Instrument (aus den glb-Boxen) und Podest-Radius, in Metern
const FUSS := {"fritz": [1.4, 1.1], "fine": [1.25, 1.1], "bongo": [0.62, 0.85], "ronny": [0.75, 0.95], "tiki": [0.36, 0.7], "quaki": [0.6, 0.7], "rosi": [0.36, 0.65]}
const B_R := 5.7       # Radius des Halbkreises um das Feuer (weiter raus steht die Zunft-Tafel, weiter rein die Sitzstaemme)
const BOGEN_X := 8.3    # Konzert-Bogen hinter der Band, man kann drunter durchlaufen
const BUEHNE_GLB := "res://models/spassviertel.glb"  # art/spassviertel.py
const B_LUECKE := 0.35  # Luft zwischen zwei Nachbarn
const B_REICH := 5.5    # so nah muss man fuer [E] an einem Musiker sein
var podeste := {}  # Mitglied -> Podest
var b_key := ""
var b_off := {}  # Mitglied -> Drehung relativ zu "schaut zum Feuer" (Modelle schauen verschieden)
var b_an := {}    # Mitglied -> spielt gerade (fuer die Geste beim Umschalten)
var b_geste := {}  # Mitglied -> [Restzeit, schaltet_an]
var b_y := {}     # Mitglied -> Grundhoehe


func reihe() -> Array:
	var r: Array = main.prog.get("band_reihe", [])
	if r.size() != REIHE.size():
		return REIHE.duplicate()
	for k in REIHE:
		if not k in r:
			return REIHE.duplicate()
	return r


func spielt(k: String) -> bool:
	return k == "fritz" or not k in main.prog.get("band_aus", [])


func da(k: String) -> bool:
	return k != "fine" or main.unlocked_zone >= FINE_ZONE


## Plaetze aller sichtbaren Musiker: Nachbarn so weit auseinander, wie Figur oder Podest breit sind (nichts steckt ineinander)
func plaetze() -> Dictionary:
	var r := reihe().filter(func(k): return da(k))
	var bogen := [0.0]
	for i in range(1, r.size()):
		var a: Array = FUSS[r[i - 1]]
		var b: Array = FUSS[r[i]]
		bogen.append(float(bogen[i - 1]) + maxf(float(a[0]) + float(b[0]), float(a[1]) + float(b[1])) + B_LUECKE)
	var out := {}
	var xf := anker_xf()
	for i in r.size():
		var w: float = (float(bogen[i]) - float(bogen[-1]) * 0.5) / B_R
		out[r[i]] = xf * (Vector3(cos(w), 0, sin(w)) * B_R)
	return out


func _knoten(k: String) -> Node3D:
	match k:
		"fine":
			return fine
		"ronny":
			return ronny
		"fritz":
			return main.sloth
		"bongo":
			return main.band.get("drum")
		"tiki":
			return main.band.get("tukan")
		"quaki":
			return main.band.get("frosch")
		"rosi":
			return main.band.get("rosi")
	return null


## Die ganze Buehne haengt an einem Anker-Knoten (Mitte = Lagerfeuer, +X = Mitte der Buehne). Wird das Camp umgebaut,
## reicht es, den Anker zu verschieben oder zu drehen; ohne Anker (headless) gilt das Lagerfeuer.
var anker: Node3D


func anker_xf() -> Transform3D:
	return anker.global_transform if anker and anker.is_inside_tree() else Transform3D(Basis(), main.FIRE_POS)


func _gesicht(n: Node3D) -> float:
	var d: Vector3 = anker_xf().origin - n.position
	return atan2(-d.x, -d.z)


func _buehne_tick() -> void:
	var r := reihe()
	var key := str(r) + str(main.prog.get("band_aus", [])) + str(main.unlocked_zone >= FINE_ZONE) + str(anker_xf())
	if key == b_key:
		return
	for k in REIHE:
		var n := _knoten(k)
		if n == null:
			return  # Band noch nicht gebaut
		if not b_off.has(k):
			# Fritz sass frueher mit dem Ruecken zum Feuer (Blick zum Camp); sein Modell schaut nach -Z, also direkt zum Feuer drehen
			b_off[k] = 0.0 if k == "fritz" else wrapf(n.rotation.y - _gesicht(n), -PI, PI)
			b_y[k] = n.position.y
	b_key = key
	if podeste.is_empty():
		for k in REIHE:
			var pd := MeshInstance3D.new()
			var pr: float = FUSS[k][1]
			pd.mesh = main.glb_mesh(BUEHNE_GLB, "BandPodest")  # Radius 1. Update 109: flach (sonst stecken die Instrumente drin), knapp über dem Pflaster
			pd.scale = Vector3(pr + 0.05, 1.0, pr + 0.05)
			main.add_child(pd)
			podeste[k] = pd
	var pl := plaetze()
	var nr := 0
	for k in reihe():
		var n := _knoten(k)
		var an := spielt(k)
		if b_an.has(k) and bool(b_an[k]) != an:
			b_geste[k] = [0.9, an]  # Geste beim Umschalten (jeder sieht sie, auch wenn es im Fritz-Fenster geschaltet wurde)
		b_an[k] = an
		n.visible = pl.has(k)  # Pause = bleibt sichtbar (Pose in _buehne_anim), nur Fine fehlt vor Zone 4
		(podeste[k] as MeshInstance3D).visible = pl.has(k)
		if not pl.has(k):
			continue
		var p: Vector3 = pl[k]
		n.position = Vector3(p.x, n.position.y, p.z)
		n.rotation.y = _gesicht(n) + float(b_off[k])
		(podeste[k] as MeshInstance3D).position = Vector3(p.x, 0.08 + 0.02 * (nr % 2), p.z)  # Pflaster oben 0.065; Nachbarn verschieden hoch (kein Flimmern)
		nr += 1
	main.drum_p = _knoten("bongo").position


## Jedes Bild: Pause-Pose (zurueckgelehnt) und die Geste beim Umschalten (an = zwei Hopser, aus = Verbeugung)
func _buehne_anim(delta: float) -> void:
	for k in b_y:
		if k == "fritz":
			continue
		var n := _knoten(k)
		var neig := 0.0 if spielt(k) else 0.14  # Pause: lehnt sich zurueck (Modelle schauen nach -Z, +X kippt nach hinten)
		var hop := 0.0
		if b_geste.has(k):
			var g: Array = b_geste[k]
			g[0] = float(g[0]) - delta
			var f := 1.0 - clampf(float(g[0]) / 0.9, 0.0, 1.0)
			if bool(g[1]):
				hop = absf(sin(f * TAU)) * 0.28
			else:
				neig = lerpf(-0.45 * sin(f * PI), 0.14, f * f)  # Verbeugung, dann zuruecklehnen
			if float(g[0]) <= 0.0:
				b_geste.erase(k)
		n.rotation.x = lerpf(n.rotation.x, neig, minf(1.0, delta * 12.0))
		n.position.y = float(b_y[k]) + hop


## Auf welchen Musiker schaut der Spieler gerade (Fadenkreuz-Richtung, nah genug)? "" = keinen
func _blick_musiker() -> String:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.band_pause():
		return ""
	var co: Vector3 = lp.blick().origin
	var fw: Vector3 = -lp.blick().basis.z
	var best := ""
	var best_d := 0.93  # etwa 21 Grad um die Blickrichtung
	for k in b_y:
		var n := _knoten(k)
		if k == "fritz" or n == null or not n.visible:
			continue  # Fritz spielt immer (ganze Band stoppen: bei Fritz oder an Bongos Trommel)
		var ziel: Vector3 = n.global_position + Vector3(0, 1.0, 0)
		if main._flat(lp.global_position).distance_to(main._flat(ziel)) > B_REICH:
			continue
		var d := fw.dot((ziel - co).normalized())
		if d > best_d:
			best_d = d
			best = k
	return best


## Konzert-Bogen mit Riesen-Gitarre, das Schild schaut zum Feuer
func _bogen() -> void:
	var n := Node3D.new()
	n.name = "KonzertBogen"
	n.position = Vector3(BOGEN_X, 0, 0)
	n.rotation.y = PI / 2
	anker.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(BUEHNE_GLB, "BandBogen")
	n.add_child(mi)
	var l: Label3D = main.funktionen.schild(n, "Fritz' Dschungel-Band", Vector3(0, 3.5, -0.15), 60, Color(0.3, 0.17, 0.07))
	l.visibility_range_end = 45.0
	main.funktionen.kollision(n, [[Vector3(0.8, 3.0, 0.8), Vector3(-3.7, 1.5, 0)], [Vector3(0.8, 3.0, 0.8), Vector3(3.7, 1.5, 0)]])


@rpc("any_peer", "call_local", "reliable")
func req_band(k: String, was: String) -> void:
	if not multiplayer.is_server() or not k in REIHE:
		return
	var r := reihe()
	var aus: Array = main.prog.get("band_aus", [])
	match was:
		"an_aus":
			if k == "fritz":
				return
			if k in aus:
				aus.erase(k)
				main.notify.rpc("%s spielt wieder mit!" % KURZ[k])
			else:
				aus.append(k)
				main.notify.rpc("%s macht Pause." % KURZ[k])
			main.prog["band_aus"] = aus
		"links", "rechts":
			var i := r.find(k)
			var j := i + (-1 if was == "links" else 1)
			if j < 0 or j >= r.size():
				return
			r[i] = r[j]
			r[j] = k
			main.prog["band_reihe"] = r
	main.sync_prog.rpc(main.prog)


## Buehnen-Plan im Fritz-Fenster: wer spielt, wer wo steht
func fill_buehne(parent: Node) -> void:
	var g: Node = main.guistil
	var r := reihe()
	g.hinweis(parent, "So steht die Band, von links nach rechts. Mit den Pfeilen tauschst du die Plätze.")
	for i in r.size():
		var k: String = r[i]
		var c: PanelContainer = main._card(parent, "card" if spielt(k) else "card_off")
		var row: HBoxContainer = main._row(c)
		var l: Label = g._label(row, "%d.  %s" % [i + 1, NAMEN[k]] + ("   (ab Zone 4)" if k == "fine" and main.unlocked_zone < FINE_ZONE else ""), 19, main.guistil.INK, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main._btn(row, "◀", i > 0, func(): req_band.rpc_id(1, k, "links")).custom_minimum_size = Vector2(56, 44)
		main._btn(row, "▶", i < r.size() - 1, func(): req_band.rpc_id(1, k, "rechts")).custom_minimum_size = Vector2(56, 44)
		var b: Button = main._btn(row, "Spielt" if spielt(k) else "Pause", k != "fritz", func(): req_band.rpc_id(1, k, "an_aus"))
		b.theme_type_variation = "AnKnopf" if spielt(k) else "AusKnopf"
		b.custom_minimum_size = Vector2(120, 44)
