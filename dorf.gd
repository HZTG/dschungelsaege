extends Node
## Update 73: Camp wird zum Dorf. Waschbaer Ronny spielt Kontrabass in Fritz' Band (Grundton jedes Akkords),
## Cousine Fine (Faultier) spielt ab Zone 4 Marimba. Baeckerin Berta verkauft Brot direkt am Stand,
## Tukan-Post bringt jeden Tag einen Brief, der Laternen-Opa zuendet abends die Lampen an.
## Abends am Feuer: Mitsingen im Takt. Bei Fritz: Duett (Noten fliegen zu dir, [E] im richtigen Moment).
## Jede zweite Nacht: Laternen-Nachtmarkt auf dem Festplatz, Waren liegen auf den Tischen, [E] kauft direkt.

var main: Node
var headless := false

const GLB := "res://models/dorf.glb"  # art/dorf.py
const RONNY := Vector3(9.0, 0, 266.4)
const FINE := Vector3(9.8, 0, 259.4)
const FINE_ZONE := 4
const BROT_POS := Vector3(-9.5, 0, 266.5)
const POST_POS := Vector3(-6.5, 0, 272.0)
const LAMPEN := [Vector3(-8, 0, 258), Vector3(-9, 0, 263), Vector3(-5, 0, 270), Vector3(4, 0, 271), Vector3(11, 0, 268)]
const MARKT := [Vector3(-11, 0, 6), Vector3(11, 0, 6), Vector3(0, 0, -13)]  # relativ zum Festplatz
const WAREN := [["tee", "WareTee", "Nachtmarkt-Tee: +8 % Schaden, 5 Min", 3.0], ["staub", "WareStaub", "Sternstaub: 1 Tempel-Juwel", 40.0], ["kiste", "WareKiste", "Wunder-Kiste: Ueberraschung!", 10.0]]
const BUFF := {"brot": 1.06, "tee": 1.08, "laune": 1.08, "duett": 1.1}
const SING_N := 16
const SING_OK := 10
const DUETT_N := 24
const LEAD := 1300.0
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
var m_start := 0
var m_hits := 0
var m_noten: Array = []   # [zeit_ms (juke-Zeit), note, getroffen, Label3D]
var m_idx := 0
var ring: MeshInstance3D
var hud: Label


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	if headless:
		return
	_klaenge()
	_band()
	_dorf()
	_markt()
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
	# Kontrabass A1 (55 Hz): gezupfte Saite, Obertoene klingen schneller ab, weicher Finger-Anschlag, Holz-Bauch
	var n := int(rate * 1.6)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in n:
		var t := float(i) / rate
		var f := 55.0 * (1.0 + 0.012 * exp(-t * 25.0))  # Saite zieht beim Anschlag kurz hoch
		var v := 0.0
		for k in range(1, 8):
			ph[k - 1] += TAU * f * k * (1.0 + 0.0008 * k * k) / rate
			v += sin(ph[k - 1]) * pow(k, -1.2) * exp(-t * (1.4 + 1.1 * k))
		var bauch := sin(TAU * 98.0 * t) * exp(-t * 9.0) * 0.12  # Resonanz vom Korpus
		var finger := sin(TAU * 38.0 * t) * exp(-t * 35.0) * 0.5 + randf_range(-1, 1) * exp(-t * 180.0) * 0.12
		s[i] = (v * (1.0 - exp(-t * 300.0)) + bauch + finger) * 0.42
	main.sfx["kontrabass"] = main._wav(s, rate)
	# Marimba C5: Grundton + Obertoene bei 3.9x und 9.2x (Holzplatte), kurzer Schlegel-Knack
	n = int(rate * 1.1)
	var m := PackedFloat32Array()
	m.resize(n)
	for i in n:
		var t := float(i) / rate
		var f := 523.25
		m[i] = (sin(TAU * f * t) * exp(-t * 4.5) + sin(TAU * f * 3.93 * t) * exp(-t * 18.0) * 0.3
			+ sin(TAU * f * 9.2 * t) * exp(-t * 60.0) * 0.12 + randf_range(-1, 1) * exp(-t * 400.0) * 0.1) * (1.0 - exp(-t * 900.0)) * 0.4
	main.sfx["marimba"] = main._wav(m, rate)


func _pool(parent: Node3D, out: Array) -> void:
	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 10.0
		p.max_distance = 120.0
		p.position = Vector3(0, 1.0, 0)
		parent.add_child(p)
		out.append(p)


func _spiel(pls: Array, snd: String, pitch: float, vol: float) -> void:
	if pls.is_empty() or float(main.cfg.sfx) <= 0.0:
		return
	var p: AudioStreamPlayer3D = pls[0]
	for q in pls:
		if not q.playing:
			p = q
			break
	p.stream = main.sfx[snd]
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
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
	var vol := -6.0
	match s:
		0:
			ton = r
			vol = -3.0
		3:
			ton = r + 7
			vol = -9.0
		4:
			ton = r + 12 if bar % 2 == 0 else r + 7
			vol = -8.0
		6:
			ton = r + 7 if bar % 2 == 0 else r + 10
			vol = -7.0
		7:
			if randf() < 0.4:
				ton = r + 12
				vol = -15.0
	if ton >= 0 and spielt("ronny"):
		_spiel(pl_bass, "kontrabass", pow(2.0, (ton - 33) / 12.0), vol)
		arm_hit = 0.16
	if fine and fine.visible and spielt("fine") and s in [0, 2, 3, 5, 6]:
		var iv: int = {0: 0, 2: 7, 3: 12, 5: 7, 6: 14}[s]
		if bar % 4 == 3:
			iv += 5 if s >= 5 else 0
		var mn := 60 + int(main.band_t.root) + iv
		_spiel(pl_mar, "marimba", pow(2.0, (mn - 72) / 12.0), -13.0 if s == 0 else -16.0)
		mal_h = 1 - mal_h
		mal_hit[mal_h] = 0.15
		mal_x[mal_h] = clampf(-0.6 + (iv % 12) * 0.1, -0.6, 0.6)


# ---------------------------------------------------------------- Band

func _band() -> void:
	ronny = Node3D.new()
	ronny.position = RONNY
	_schau(ronny, main.FIRE_POS)
	main.add_child(ronny)
	_part(ronny, "Waschbaer", Vector3.ZERO)
	ronny_arm = _part(ronny, "WArm", main.glb_pos(GLB, "WArm"))
	bass_n = Node3D.new()
	bass_n.position = Vector3(0.1, 0, -0.38)
	bass_n.scale = Vector3.ONE * 1.15
	bass_n.rotation = Vector3(0.12, 0, -0.18)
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
	for pn in ["FritzKoerper", "FritzKopf", "FritzArm"]:
		var mm := MeshInstance3D.new()
		mm.mesh = main.glb_mesh("res://models/faultier.glb", pn)
		mm.position = main.glb_pos("res://models/faultier.glb", pn)
		mm.name = pn
		_hell(mm)
		fine_fz.add_child(mm)
	for k in 2:
		schlegel.append(_part(fine, "Schlegel", Vector3(-0.3 + 0.6 * k, 0.8, -0.75)))
	main._label("Cousine Fine", Vector3(0, 2.4, 0), fine, 30).visibility_range_end = 25.0
	_pool(fine, pl_mar)


## Fine ist heller und rosiger als Fritz
func _hell(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m = mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			var d: StandardMaterial3D = m.duplicate()
			d.albedo_color = d.albedo_color * Color(1.25, 1.1, 1.05)
			mi.set_surface_override_material(i, d)


# ---------------------------------------------------------------- Dorf: Baeckerin, Post, Laternen-Opa

func _dorf() -> void:
	var st := Node3D.new()
	st.position = BROT_POS
	_schau(st, main.CENTER)
	main.add_child(st)
	_part(st, "Brotstand", Vector3.ZERO)
	berta = _part(st, "Baeckerin", Vector3(0, 0, 0.85), PI)
	berta.rotation.y = 0.0
	for k in 5:
		brote.append(_part(st, "Brot", Vector3(-0.7 + k * 0.35, 0.96, -0.05), randf_range(-0.3, 0.3)))
	main._label("Berthas Brot", Vector3(0, 2.9, 0), st, 34).visibility_range_end = 30.0
	var bf := Node3D.new()
	bf.position = POST_POS
	_schau(bf, main.CENTER)
	main.add_child(bf)
	_part(bf, "Briefkasten", Vector3.ZERO)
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
		var ln := MeshInstance3D.new()
		ln.mesh = main.glb_mesh("res://models/werkstatt.glb", "GLaterne")
		ln.position = p
		main.add_child(ln)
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
		_part(n, "Waschbaer", Vector3(0, 0, 0.75), PI).rotation.y = 0.0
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
	if headless or main == null or not main.in_game or ronny == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var spielt: bool = main.juke != null and main.juke.playing
	arm_hit = maxf(0.0, arm_hit - delta)
	ronny_arm.rotation.x = -0.9 if arm_hit > 0.08 else (-0.2 if arm_hit > 0.0 else -0.5)
	ronny.get_child(0).position.y = absf(sin(t * PI * 1000.0 / maxf(150.0, main.juke.beat_ms))) * 0.05 if spielt else 0.0
	bass_n.rotation.z = -0.18 + (sin(t * 3.0) * 0.04 if spielt else 0.0)
	fine.visible = main.unlocked_zone >= FINE_ZONE and spielt("fine")
	_buehne_tick()
	if fine.visible:
		for k in 2:
			mal_hit[k] = maxf(0.0, mal_hit[k] - delta)
			var sg: MeshInstance3D = schlegel[k]
			sg.position = sg.position.lerp(Vector3(mal_x[k] + (0.08 if k == 1 else -0.08), 0.8 if mal_hit[k] > 0.07 else 1.05, -0.75), minf(1.0, delta * 25.0))
		fine_fz.get_node("FritzKopf").rotation.z = sin(t * (4.0 if spielt else 1.2)) * 0.2
	berta.rotation.y = sin(t * 0.7) * 0.3
	post_tukan.visible = brief_da()
	post_tukan.position.y = 2.2 + sin(t * 3.0) * 0.12
	_opa_tick(t)
	var offen := markt_offen()
	for n in markt:
		n.visible = offen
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
	var ziel := BROT_POS + Vector3(2.2, 0, 1.8)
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
		return ["dorf", "takt"]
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
	if _feuer_abend() and pp.distance_to(Vector2(main.FIRE_POS.x, main.FIRE_POS.z)) < 6.5:
		return ["dorf", "singen"]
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
		"singen":
			return "[E] Am Lagerfeuer mitsingen! Drück [E] im Takt, wenn der Ring klein ist."
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"takt":
			_treffer()
		"brot":
			req_brot.rpc_id(1)
		"post":
			if brief_da():
				req_brief.rpc_id(1)
		"markt":
			req_markt.rpc_id(1, int(t[2]))
		"singen":
			starte("sing")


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
	return m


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
	main._tell(s, "Berta: \"Frisch aus dem Ofen!\"  +6 % Schaden fuer 6 Minuten.")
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
			main._tell(s, "Warmer Nachtmarkt-Tee: +8 % Schaden fuer 5 Minuten.")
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
func req_lohn(art: String, hits: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if art == "laune" and hits >= SING_OK:
		_buff(s, "laune", 300.0)
		main._send_team(0, "%s singt mit der Band am Lagerfeuer! Gute Laune: +8 %% Schaden fuer 5 Minuten." % main._pname(s))
	elif art == "duett" and hits >= DUETT_N * 6 / 10:
		_buff(s, "duett", 240.0)
		main._send_team(0, "%s spielt ein Duett mit Fritz! (%d/%d Noten)  +10 %% Schaden fuer 4 Minuten." % [main._pname(s), hits, DUETT_N])


# ---------------------------------------------------------------- Mitsingen & Duett (lokal)

func starte(art: String) -> void:
	if main.juke == null or not main.juke.playing:
		main.notify_local("Fritz spielt gerade nicht. Wuensch dir ein Lied!")
		return
	modus = art
	m_hits = 0
	m_idx = 0
	m_noten.clear()
	var now: int = Time.get_ticks_msec() - main.juke.start_ms
	if art == "sing":
		var bm: int = maxi(150, main.juke.beat_ms)
		var b0: int = (now / bm + 2) * bm
		for i in SING_N:
			m_noten.append([b0 + i * bm, 0, false, null])
		if ring == null:
			ring = MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.9
			tm.outer_radius = 1.05
			ring.mesh = tm
			var mt := StandardMaterial3D.new()
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mt.albedo_color = Color(1, 0.8, 0.3)
			mt.emission_enabled = true
			mt.emission = Color(1, 0.6, 0.2)
			ring.mesh.surface_set_material(0, mt)
			main.add_child(ring)
		ring.visible = true
	else:
		var nt: PackedInt32Array = main.juke.notes
		var last := -9999
		var i := 0
		while i * 3 + 2 < nt.size() and m_noten.size() < DUETT_N:
			var n := nt[i * 3]
			var st := nt[i * 3 + 1]
			if n < main.juke.ACC and st > now + int(LEAD) and st - last >= 300:
				m_noten.append([st, n, false, null])
				last = st
			i += 1
		if m_noten.size() < 6:
			modus = ""
			main.notify_local("Das Lied ist fast vorbei. Versuch es beim naechsten Lied!")
			return
	if hud.get_parent() == null:
		main.ui_root.add_child(hud)
	hud.visible = true


func _modus_tick() -> void:
	if modus == "":
		return
	var juke = main.juke
	if not juke.playing or main.local_player == null:
		_ende()
		return
	var now: int = Time.get_ticks_msec() - juke.start_ms
	var pp: Vector3 = main.local_player.global_position
	if modus == "sing":
		var bm: int = maxi(150, juke.beat_ms)
		var ph := float(posmod(now, bm)) / bm
		ring.position = main.FIRE_POS + Vector3(0, 0.4, 0)
		var sc := lerpf(2.6, 1.0, ph)
		ring.scale = Vector3(sc, 1, sc)
		if pp.distance_to(main.FIRE_POS) > 12.0:
			_ende()
			return
	else:
		var von: Vector3 = main.sloth.global_position + Vector3(0, 2.0, 0)
		for e in m_noten:
			var dt := float(int(e[0]) - now)
			if dt > LEAD or e[2]:
				continue
			if e[3] == null and dt > -FENSTER:
				var lb: Label3D = main._label("♪", von, main, 90)
				lb.modulate = Color(1, 0.85, 0.3)
				e[3] = lb
			if e[3] != null:
				var lb2: Label3D = e[3]
				lb2.global_position = von.lerp(pp + Vector3(0, 1.6, 0), clampf(1.0 - dt / LEAD, 0.0, 1.2))
				if dt < -FENSTER:
					lb2.queue_free()
					e[3] = null
					e[2] = true  # verpasst
		if pp.distance_to(main.sloth.global_position) > 14.0:
			_ende()
			return
	var letzt: int = int(m_noten[m_noten.size() - 1][0])
	hud.text = ("Mitsingen: %d / %d im Takt" if modus == "sing" else "Duett mit Fritz: %d / %d Noten") % [m_hits, m_noten.size()]
	if now > letzt + FENSTER + 200:
		_ende()


func _treffer() -> void:
	var now: int = Time.get_ticks_msec() - main.juke.start_ms
	var best := -1
	var bd := FENSTER + 1
	for i in m_noten.size():
		var e: Array = m_noten[i]
		if e[2] and modus == "duett":
			continue
		var d := absi(int(e[0]) - now)
		if d < bd and not (modus == "sing" and e[2]):
			bd = d
			best = i
	if best < 0:
		main.play_sfx("klack", null, -10.0, 0.8)
		return
	var e: Array = m_noten[best]
	e[2] = true
	m_hits += 1
	if modus == "sing":
		main.play_sfx("gesang", main.FIRE_POS, -8.0, pow(2.0, (int(main.band_t.root) + [0, 4, 7, 12][m_hits % 4] - 7) / 12.0))
		ring.scale *= 1.25
	else:
		main.juke._pluck(clampi(int(e[1]) + 12, 36, 88))
		if e[3] != null:
			(e[3] as Label3D).queue_free()
			e[3] = null


func _ende() -> void:
	if modus == "":
		return
	var art := "laune" if modus == "sing" else "duett"
	var hits := m_hits
	var n := m_noten.size()
	modus = ""
	hud.visible = false
	if ring:
		ring.visible = false
	for e in m_noten:
		if e[3] != null:
			(e[3] as Label3D).queue_free()
	m_noten.clear()
	if (art == "laune" and hits >= SING_OK) or (art == "duett" and hits >= DUETT_N * 6 / 10):
		req_lohn.rpc_id(1, art, hits)
	else:
		main.notify_local("%d von %d getroffen. Fast! Probier es nochmal." % [hits, n])


# ---------------------------------------------------------------- Update 75: Buehne (Adrian: "Band besser sortiert, einstellen wer spielt und wo")
# Alle Musiker stehen im Halbkreis oestlich vom Lagerfeuer auf Holz-Podesten und schauen zum Feuer.
# prog.band_reihe = Reihenfolge der Plaetze, prog.band_aus = wer Pause macht (Fritz spielt immer).

const REIHE := ["fine", "bongo", "fritz", "ronny", "tiki", "quaki", "rosi"]
const NAMEN := {"fine": "Cousine Fine (Marimba)", "bongo": "Affe Bongo (Trommeln)", "fritz": "Faultier Fritz (Gitarre)", "ronny": "Waschbär Ronny (Kontrabass)",
	"tiki": "Tukan Tiki (Flöte)", "quaki": "Frosch Quaki (Rasseln)", "rosi": "Papagei Rosi (Gesang)"}
const B_R := 6.6
const B_WINKEL := 0.38  # Abstand der Plaetze im Halbkreis (rad)
var podeste: Array = []
var b_key := ""
var b_off := {}  # Mitglied -> Drehung relativ zu "schaut zum Feuer" (Modelle schauen verschieden)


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


func platz(i: int) -> Vector3:
	var a := (i - (REIHE.size() - 1) * 0.5) * B_WINKEL
	return main.FIRE_POS + Vector3(cos(a), 0, sin(a)) * B_R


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


func _gesicht(n: Node3D) -> float:
	var d: Vector3 = main.FIRE_POS - n.position
	return atan2(-d.x, -d.z)


func _buehne_tick() -> void:
	var r := reihe()
	var key := str(r) + str(main.prog.get("band_aus", [])) + str(main.unlocked_zone >= FINE_ZONE)
	if key == b_key:
		return
	for k in REIHE:
		var n := _knoten(k)
		if n == null:
			return  # Band noch nicht gebaut
		if not b_off.has(k):
			b_off[k] = wrapf(n.rotation.y - _gesicht(n), -PI, PI)
	b_key = key
	if podeste.is_empty():
		for i in REIHE.size():
			var pd := MeshInstance3D.new()
			pd.mesh = main._cyl(0.95, 1.0, 0.16, 10)
			pd.material_override = _holz()
			main.add_child(pd)
			podeste.append(pd)
		var schild: Label3D = main._label("Fritz' Dschungel-Band", platz(3) + Vector3(2.2, 3.4, 0), main, 40)
		schild.modulate = Color(1, 0.85, 0.4)
		schild.visibility_range_end = 35.0
	for i in r.size():
		var k: String = r[i]
		var n := _knoten(k)
		var p := platz(i)
		var y := n.position.y
		n.position = Vector3(p.x, y, p.z)
		n.rotation.y = _gesicht(n) + float(b_off[k])
		var an: bool = spielt(k) and (k != "fine" or main.unlocked_zone >= FINE_ZONE)
		n.visible = an
		(podeste[i] as MeshInstance3D).position = Vector3(p.x, 0.05, p.z)
	main.drum_p = _knoten("bongo").position


func _holz() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.36, 0.2)
	m.roughness = 0.9
	return m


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
			else:
				aus.append(k)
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
	var r := reihe()
	main._lbl(parent, 17, Color(1, 0.9, 0.62)).text = "Bühne: von links nach rechts (vom Feuer aus gesehen). Pause = Musiker setzt aus."
	for i in r.size():
		var k: String = r[i]
		var c: PanelContainer = main._card(parent, "card" if spielt(k) else "card_off")
		var row: HBoxContainer = main._row(c)
		var l: Label = main._lbl(row, 18, main.INK)
		l.text = "%d.  %s" % [i + 1, NAMEN[k]] + ("   (ab Zone 4)" if k == "fine" and main.unlocked_zone < FINE_ZONE else "")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main._btn(row, "◀", i > 0, func(): req_band.rpc_id(1, k, "links")).custom_minimum_size = Vector2(50, 44)
		main._btn(row, "▶", i < r.size() - 1, func(): req_band.rpc_id(1, k, "rechts")).custom_minimum_size = Vector2(50, 44)
		var b: Button = main._btn(row, "Spielt" if spielt(k) else "Pause", k != "fritz", func(): req_band.rpc_id(1, k, "an_aus"))
		b.custom_minimum_size = Vector2(110, 44)
