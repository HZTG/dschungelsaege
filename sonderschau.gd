extends CanvasLayer
## Runde 216: was man an den verrückten Tagen aus sondertag.gd sieht und hört. Läuft auf jedem Rechner für sich, der Host sagt nur den Tag an.
## - "kopf"    Riesenkopf-Tag: jeder Kopf (Spieler, Leute, Tiere) wächst mit einem Boing auf mehr als das Doppelte. Alle reden dumpfer.
## - "stumm"   Stummfilm-Tag: schwarz-weiß über die Sättigung, die im letzten Bildschritt sowieso gerechnet wird (kostet nichts). Klaviermusik,
##             Geräusche ganz leise, und was jemand sagt, steht auf einer schwarzen Texttafel. Kein Filter über das Bild, nur ein paar Kratzer.
## - "musical" Musical-Tag: alle singen (brabbeln.gd holt sich die Tonhöhe aus ton()), wiegen sich im Takt, und dreimal am Tag singt das ganze Camp.

const GROSS := 2.15
const KEIN_KOPF := ["RiesenKopf", "RohrKopf", "GuertelKopf", "PusteKopf"]
const LEISE := -13.0          # Geräusche im Stummfilm
const RATE := 11025
const KRACH := {"fall": "KRRRACH!", "hk_sturz": "KRRRACH!", "donner": "GRUMMEL!", "warnung": "OH NEIN!", "fanfare": "TUSCH!", "quiek": "QUIEK!", "hupe": "TÖÖÖT!"}
const TAKT := 0.27            # Sekunden je Ton im Musical
const MELODIE := [0, 4, 7, 4, 9, 7, 4, 2, 0, 4, 7, 12, 11, 7, 9, 7, 5, 9, 12, 9, 7, 4, 2, 4, 5, 7, 4, 2, 0, 2, 4, 0]
const AUFTRITT := [0.36, 0.52, 0.66]   # Tageszeit: das ganze Camp singt
const AUFTRITT_S := 17.0
const CHOR := ["Wir sägen, wir sägen, den ganzen lieben Tag!", "Und fällt mal ein Baum um, dann war es nur ein Schlag!", "Die Affen, die Affen, die klauen meinen Hut!", "Das macht nichts, das macht nichts, der steht ihnen so gut!",
	"Ein Brett hier, ein Brett da, ein Splitter in der Hand!", "Wir singen, wir springen, quer durch das ganze Land!"]

var main: Node
var fk: Node
var tag_ := ""                # was gerade gezeigt wird
var uhr := 0.0
# Riesenkopf
var koepfe := {}              # Knoten -> {g: Größe vorher, t: 0..1}
var suche_: Array = []        # noch zu durchsuchende Knoten
var such_t := 0.0
# Stummfilm
var tafel: Control
var satt := -1.0
var kontrast := 1.0
var klavier: AudioStreamPlayer
var klavier_wav: AudioStreamWAV
var aufgabe := -1
var zeile := ""
var zeile_s := 0.0
var gross_s := 0.0            # so lange steht die große Titel-Tafel
var gross_text: Array = []
var kratz := 0.0
var krach_ms := 0
# Musical
var gewiegt := {}
var ton_t := 0.0
var auftritt := -1.0
var war_zeit := -1.0


func _ready() -> void:
	layer = -1
	tafel = Control.new()
	tafel.set_anchors_preset(Control.PRESET_FULL_RECT)
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.draw.connect(_malen)
	tafel.visible = false
	add_child(tafel)
	klavier = AudioStreamPlayer.new()
	klavier.bus = preload("res://jukebox.gd").band_bus()
	add_child(klavier)


func _exit_tree() -> void:
	if aufgabe >= 0:
		WorkerThreadPool.wait_for_task_completion(aufgabe)


## Neuer Tag: das Alte weg, das Neue an
func zeige(art: String) -> void:
	if art == tag_:
		return
	match tag_:
		"kopf":
			if get_tree().node_added.is_connected(_neuer_knoten):
				get_tree().node_added.disconnect(_neuer_knoten)
			suche_.clear()
		"stumm":
			if main.env_res and satt >= 0.0:
				main.env_res.adjustment_saturation = satt
				main.env_res.adjustment_contrast = kontrast
			tafel.visible = false
			klavier.stop()
		"musical":
			auftritt = -1.0
			for w in gewiegt:
				if is_instance_valid(w):
					w.rotation.z = 0.0
			gewiegt.clear()
	tag_ = art
	uhr = 0.0
	match art:
		"kopf":
			suche_ = [main]
			get_tree().node_added.connect(_neuer_knoten)
		"stumm":
			if main.env_res:
				satt = main.env_res.adjustment_saturation
				kontrast = main.env_res.adjustment_contrast
			tafel.visible = true
			titel(["EIN TAG IM DSCHUNGEL", "Ein Film ohne Ton, dafür mit viel Holz"], 5.0)
			if klavier_wav == null and aufgabe < 0:
				aufgabe = WorkerThreadPool.add_task(func(): klavier_wav = klavierrolle())
		"musical":
			war_zeit = -1.0


func _process(delta: float) -> void:
	if tag_ == "" and koepfe.is_empty():
		return
	uhr += delta
	if tag_ == "kopf" or not koepfe.is_empty():
		_koepfe(delta)
	if tag_ == "stumm":
		_stumm(delta)
	elif tag_ == "musical":
		_musical(delta)


# ---------------------------------------------------------------- Riesenkopf-Tag

func _neuer_knoten(n: Node) -> void:
	if n is MeshInstance3D and suche_.size() < 4000:
		suche_.append(n)


## Ein Kopf ist, was Kopf heißt, klein genug ist und am Hals gedreht wird
static func ist_kopf(n: MeshInstance3D) -> bool:
	if n.mesh == null:
		return false
	var nm: String = n.mesh.resource_name.get_slice("_", n.mesh.resource_name.get_slice_count("_") - 1)
	if not (nm.ends_with("Kopf") or nm.ends_with("Head") or str(n.name) == "Head") or nm in KEIN_KOPF:
		return false
	var b := n.mesh.get_aabb()
	return b.size.length() < 2.6 and b.get_center().length() < 0.9


## In Häppchen durch die ganze Welt, damit nichts ruckelt
func _koepfe(delta: float) -> void:
	for i in mini(250, suche_.size()):
		var n = suche_.pop_back()
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D and n.is_inside_tree() and n.get_viewport() == main.get_viewport() and not koepfe.has(n) and ist_kopf(n):
			var schon := false   # Haare oder Hut im Kopf heißen manchmal auch Kopf: nur der äußerste wächst
			var e: Node = n.get_parent()
			while e and e != main:
				schon = schon or koepfe.has(e)
				e = e.get_parent()
			if not schon:
				koepfe[n] = {"g": n.scale, "t": 0.0}
		for k in n.get_children():
			if not k is SubViewport:
				suche_.append(k)
	var an := tag_ == "kopf"
	if an:
		for p in main.players_node.get_children():
			if p.get("head") and not koepfe.has(p.head):
				koepfe[p.head] = {"g": p.head.scale, "t": 0.0}
				main.play_sfx("boing", p.global_position, -6.0, 0.7)
	for n in koepfe.keys():
		if not is_instance_valid(n):
			koepfe.erase(n)
			continue
		var k: Dictionary = koepfe[n]
		if an and k.t >= 1.0:
			continue
		k.t = clampf(k.t + delta * (0.9 if an else -1.5), 0.0, 1.0)
		n.scale = k.g * kopf_gr(k.t)
		if not an and k.t <= 0.0:
			n.scale = k.g
			koepfe.erase(n)


## Federt beim Wachsen über und zurück
static func kopf_gr(t: float) -> float:
	return 1.0 + (GROSS - 1.0) * (1.0 - pow(1.0 - t, 2.0) * cos(t * 14.0)) if t > 0.0 and t < 1.0 else (GROSS if t >= 1.0 else 1.0)


# ---------------------------------------------------------------- Stummfilm-Tag

## Lautstärke-Zuschlag für jedes Geräusch (main.play_sfx). Große Geräusche stehen dafür auf der Tafel
func geraeusch(nm: String, pos) -> float:
	if tag_ != "stumm" or nm == "marimba":
		return 0.0
	if KRACH.has(nm) and Time.get_ticks_msec() - krach_ms > 9000 and main.local_player and (pos == null or main.local_player.global_position.distance_to(pos) < 30.0):
		krach_ms = Time.get_ticks_msec()
		zeile = tr(KRACH[nm])
		zeile_s = 1.6
	return LEISE


func titel(t: Array, sek: float) -> void:
	gross_text = t
	gross_s = sek


func _stumm(delta: float) -> void:
	if main.env_res and main.env_res.adjustment_saturation > 0.0:   # nach dem Laden stellt das Spiel seine Farben manchmal neu
		main.env_res.adjustment_saturation = 0.0
		main.env_res.adjustment_contrast = kontrast * 1.12
	if aufgabe >= 0 and WorkerThreadPool.is_task_completed(aufgabe):
		WorkerThreadPool.wait_for_task_completion(aufgabe)
		aufgabe = -1
	var soll: bool = not main.film.an and not main.funktionen.bandheld.spiele and not main.get_tree().paused
	if klavier_wav and not klavier.playing and soll:
		klavier.stream = klavier_wav
		klavier.play()
	klavier.stream_paused = not soll
	klavier.volume_db = -11.0 if zeile_s <= 0.0 else -8.0
	gross_s -= delta
	zeile_s -= delta
	if zeile_s <= 0.3:
		for b in fk.sprechblasen.an:
			if is_instance_valid(b) and not fk.sprechblasen.an[b].zu and b.visible and b.text != "":
				var s: String = b.atr(b.text).replace("\n", " ")
				if s != zeile or zeile_s > 0.0:
					zeile = s
					zeile_s = 1.8 + s.length() * 0.045
				else:
					zeile_s = 0.35
				break
	kratz -= delta
	if kratz <= 0.0:
		kratz = 0.12
		tafel.visible = main.ui_root.visible and main.overlay_kind == ""
		tafel.queue_redraw()


func _malen() -> void:
	var gr := tafel.size
	var f: Font = main.font_bold
	if f == null:
		return
	if not main.cfg.sanft:
		for i in 2:
			if randf() < 0.55:
				var x := randf() * gr.x
				tafel.draw_line(Vector2(x, 0), Vector2(x + randf_range(-6, 6), gr.y), Color(1, 1, 1, randf_range(0.05, 0.2)), 1.0)
		for i in 4:
			tafel.draw_circle(Vector2(randf() * gr.x, randf() * gr.y), randf_range(1.0, 3.0), Color(0, 0, 0, 0.5) if randf() < 0.5 else Color(1, 1, 1, 0.4))
	if gross_s > 0.0:
		var a := clampf(gross_s * 1.5, 0.0, 1.0)
		var r := Rect2(gr * Vector2(0.2, 0.26), gr * Vector2(0.6, 0.38))
		_rahmen(r, a)
		_schrift(f, tr(gross_text[0]), r, 0.44, 46, a)
		_schrift(f, tr(gross_text[1]), r, 0.72, 22, a)
	elif zeile_s > 0.0 and zeile != "":
		var a := clampf(zeile_s * 3.0, 0.0, 1.0)
		var gross: int = 24 if main.mobile else 26
		var br := minf(gr.x * 0.5, f.get_string_size(zeile, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x + 70.0)
		var h := f.get_multiline_string_size(zeile, HORIZONTAL_ALIGNMENT_CENTER, br - 60.0, gross).y + 44.0
		var r := Rect2((gr.x - br) * 0.5, gr.y * 0.7 - h, br, h)
		_rahmen(r, a)
		tafel.draw_multiline_string(f, r.position + Vector2(30, 22 + f.get_ascent(gross)), zeile, HORIZONTAL_ALIGNMENT_CENTER, br - 60.0, gross, -1, Color(0.96, 0.95, 0.9, a))


func _schrift(f: Font, t: String, r: Rect2, y: float, gross: int, a: float) -> void:
	while gross > 12 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > r.size.x - 60.0:
		gross -= 2
	tafel.draw_string(f, Vector2(r.position.x, r.position.y + r.size.y * y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, gross, Color(0.96, 0.95, 0.9, a))


## Schwarze Tafel mit doppelter weißer Linie und Schnörkeln in den Ecken
func _rahmen(r: Rect2, a: float) -> void:
	tafel.draw_rect(r, Color(0.04, 0.04, 0.045, 0.93 * a))
	var w := Color(0.92, 0.91, 0.86, a)
	tafel.draw_rect(r.grow(-8.0), w, false, 2.0)
	tafel.draw_rect(r.grow(-13.0), Color(w, a * 0.5), false, 1.0)
	for e in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		var p := r.position + Vector2(8 + e[0] * (r.size.x - 16), 8 + e[1] * (r.size.y - 16))
		tafel.draw_circle(p, 7.0, Color(0.04, 0.04, 0.045, a))
		tafel.draw_arc(p, 6.0, 0, TAU, 14, w, 2.0)
		tafel.draw_circle(p, 2.0, w)


## Ein selbst erfundener Ragtime: 16 Takte, links Bass und Akkord im Wechsel, rechts eine hüpfende Melodie. Läuft im Hintergrund, 32 Sekunden
static func klavierrolle() -> AudioStreamWAV:
	var ak := [[0, 4, 7], [0, 4, 7], [9, 13, 16], [9, 13, 16], [2, 6, 9], [7, 11, 14], [0, 4, 7], [7, 11, 14], [5, 9, 12], [5, 8, 12], [0, 4, 7], [9, 13, 16], [2, 6, 9], [7, 11, 17], [0, 4, 7], [0, 4, 7]]
	var achtel := RATE / 4
	var aus := PackedFloat32Array()
	aus.resize(achtel * 8 * ak.size())
	var toene := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1921
	for t in ak.size():
		var a: Array = ak[t]
		for h in 4:
			var ab := (t * 8 + h * 2) * achtel
			if h % 2 == 0:
				_taste(aus, toene, int(a[0 if h == 0 else 2]) - 24, ab, 0.34)
				_taste(aus, toene, int(a[0 if h == 0 else 2]) - 12, ab, 0.2)
			else:
				for n in a:
					_taste(aus, toene, int(n) - 12, ab, 0.13)
		var muster: Array = [[0, 1, 3, 4, 6], [0, 1, 3, 5, 6, 7], [0, 2, 3, 5, 6]][rng.randi() % 3]
		var stufe := rng.randi() % 3
		for h in muster:
			stufe = clampi(stufe + [-1, 1, 1, -2, 2][rng.randi() % 5], 0, 5)
			var n: int = int(a[stufe % 3]) + 12 * (stufe / 3) + 12
			if h % 2 == 1 and rng.randf() < 0.35:
				_taste(aus, toene, n - 1, (t * 8 + h) * achtel - achtel / 4, 0.12)   # kleiner Vorschlag
			_taste(aus, toene, n, (t * 8 + h) * achtel, 0.3)
	var by := PackedByteArray()
	by.resize(aus.size() * 2)
	for i in aus.size():
		by.encode_s16(i * 2, int(clampf(aus[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = by
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = aus.size()
	return w


## Ein verstimmtes Kneipenklavier: zwei Saiten knapp daneben, hoher Klang verfliegt schneller
static func _taste(aus: PackedFloat32Array, toene: Dictionary, halb: int, ab: int, laut: float) -> void:
	if not toene.has(halb):
		var f := 261.63 * pow(2.0, halb / 12.0)
		var s := PackedFloat32Array()
		var n := int(RATE * 0.62)
		s.resize(n)
		for i in n:
			var t := float(i) / RATE
			var w := TAU * f * t
			s[i] = (sin(w) + sin(w * 1.006) * 0.8 + sin(w * 2.003) * 0.5 * exp(-t * 4.0) + sin(w * 3.01) * 0.3 * exp(-t * 7.0)) * 0.4 * exp(-t * 4.2) * minf(1.0, i / 25.0) * minf(1.0, (n - i) / 200.0)
		toene[halb] = s
	var q: PackedFloat32Array = toene[halb]
	var ende := aus.size()
	for i in q.size():
		var j := (ab + i + ende) % ende   # das Ende klingt in den Anfang hinein, darum hört man keine Naht
		aus[j] += q[i] * laut


# ---------------------------------------------------------------- Musical-Tag

## Tonhöhe für den, der gerade redet (brabbeln.gd, zehnmal je Sekunde)
func ton() -> float:
	return pow(2.0, float(MELODIE[int(uhr / TAKT) % MELODIE.size()] - 4) / 12.0)


func _musical(delta: float) -> void:
	var singt := false
	for k in fk.sprechblasen.brabbeln.kanal:
		if k.b != null and is_instance_valid(k.b):
			singt = true
			var wer = k.b.get_meta("wer") if k.b.has_meta("wer") else k.b.get_parent()
			if wer is Node3D and k.b.position.length() < 6.0:
				gewiegt[wer] = 1.4
	# dreimal am Tag das ganze Camp. Die Uhr geht überall gleich, darum singen alle Rechner zugleich
	var z: float = main.day_time
	for a in AUFTRITT:
		if war_zeit >= 0.0 and war_zeit < a and z >= a and z - war_zeit < 0.05 and main._dist_c(main.local_player.global_position) < main.ZR[0]:
			auftritt = 0.0
			uhr = 0.0
			main.show_banner("GROSSER AUFTRITT!", "Das ganze Camp singt.")
	war_zeit = z
	if auftritt >= 0.0:
		_auftritt(delta)
		singt = true
	ton_t -= delta
	if singt and ton_t <= 0.0:
		ton_t = TAKT
		var i := int(uhr / TAKT)
		main.play_sfx("marimba", null, -9.0, ton() * 0.5, true)
		if i % 2 == 0:
			main.play_sfx("holzblock" if i % 4 else "conga", null, -13.0, 1.0)
	for w in gewiegt.keys():
		if not is_instance_valid(w):
			gewiegt.erase(w)
			continue
		gewiegt[w] -= delta
		if gewiegt[w] <= 0.0:
			w.rotation.z = 0.0
			gewiegt.erase(w)
		else:
			w.rotation.z = sin(uhr * PI / TAKT * 0.5) * 0.13 * minf(1.0, gewiegt[w] * 2.0)


func _auftritt(delta: float) -> void:
	var vorher := int(auftritt / 2.8)
	auftritt += delta
	var jetzt := int(auftritt / 2.8)
	var da := []
	if jetzt != vorher or auftritt - delta <= 0.0:
		for b in get_tree().get_nodes_in_group("sprechblase"):
			var wer = b.get_meta("wer") if b.has_meta("wer") else b.get_parent()
			if wer is Node3D and wer.is_visible_in_tree() and wer.global_position.distance_to(main.local_player.global_position) < 34.0 and b.position.length() < 6.0:
				gewiegt[wer] = 3.2
				da.append(b)
		da.shuffle()
		if jetzt < CHOR.size():
			for b in da.slice(0, 2):
				var alt := [b.text, b.visible]
				b.text = CHOR[jetzt]
				b.visible = true
				get_tree().create_timer(2.6).timeout.connect(func():
					if is_instance_valid(b) and b.text == CHOR[jetzt]:
						b.text = alt[0]
						b.visible = alt[1])
	if auftritt > AUFTRITT_S:
		auftritt = -1.0
		main.play_sfx("applaus", null, -4.0)
		main.confetti_at(main.local_player.global_position + Vector3(0, 3.0, 0))


## Noten neben der Sprechblase (sprechblasen.gd): ein Punkt mit Hals und Fähnchen
static func note(c: Control, p: Vector2, a: float, t: float) -> void:
	p.y += sin(t * 6.0 + p.x) * 4.0
	var f := Color(0.75, 0.2, 0.35, a)
	c.draw_circle(p, 5.0, f)
	c.draw_line(p + Vector2(4.5, 0), p + Vector2(4.5, -18), f, 2.5)
	c.draw_line(p + Vector2(4.5, -18), p + Vector2(12, -12), f, 3.0)


func selbsttest() -> Array:
	var f := []
	if absf(kopf_gr(1.0) - GROSS) > 0.001 or kopf_gr(0.0) != 1.0 or kopf_gr(0.5) < 1.0 or kopf_gr(0.5) > 3.2:
		f.append("sonderschau Kopfgröße")
	var kn := Node3D.new()
	main.add_child(kn)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.resource_name = "x_TestKopf"
	kn.add_child(mi)
	zeige("kopf")
	suche_ = [kn]
	for i in 30:
		_koepfe(0.1)
	if absf(mi.scale.x - GROSS) > 0.01 or absf(main.local_player.head.scale.x - GROSS) > 0.01:
		f.append("sonderschau: Köpfe wachsen nicht %s %s" % [mi.scale, main.local_player.head.scale])
	zeige("")
	for i in 30:
		_koepfe(0.1)
	if mi.scale != Vector3.ONE or main.local_player.head.scale != Vector3.ONE or not koepfe.is_empty():
		f.append("sonderschau: Köpfe bleiben groß")
	kn.queue_free()
	var war: float = main.env_res.adjustment_saturation if main.env_res else 1.0
	zeige("stumm")
	_stumm(0.1)
	if main.env_res and main.env_res.adjustment_saturation != 0.0:
		f.append("sonderschau: nicht schwarz-weiß")
	if geraeusch("fall", null) != LEISE or zeile == "":
		f.append("sonderschau: keine Tafel zum Krach")
	zeige("")
	if main.env_res and absf(main.env_res.adjustment_saturation - war) > 0.001 or geraeusch("fall", null) != 0.0:
		f.append("sonderschau: Farben kommen nicht zurück")
	var t0 := Time.get_ticks_msec()
	var w := klavierrolle()
	print("KLAVIER %.1f s Musik in %d ms, %d kB" % [w.data.size() / 2.0 / RATE, Time.get_ticks_msec() - t0, w.data.size() / 1024])
	if w.data.size() < RATE * 50:
		f.append("sonderschau: Klavier zu kurz")
	zeige("musical")
	if ton() <= 0.3 or ton() > 2.5:
		f.append("sonderschau: Ton %f" % ton())
	zeige("")
	return f
