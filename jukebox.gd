extends Node
## v17: Fritz' Jukebox. Spielt Melodien als gezupfte Gitarre (Karplus-Strong, im Spiel erzeugt).
## Lieder: eigene Lieder als Text, eigene MIDI-Dateien in user://lieder/,
## und eine Online-Bibliothek (lieder/index.json im GitHub-Repo), die mit 1 Klick geladen wird.

const LIB_URL := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/lieder/"
const LIB_STEAM := "res://lieder/"   # auf Steam liegt die Bibliothek im Paket (addons/steam_paket), dort wird nichts aus dem Netz geholt
const PLATTFORM := preload("res://plattform.gd")
const DIR := "user://lieder/"
const RATE := 32000
const SATZ := preload("res://bandsatz.gd")

## Update 187: nur noch eigene Lieder, komponiert in art/klang/lieder.py. Jedes hat Strophe, Refrain, Brücke und alle sieben Stimmen.
static var SONGS: Array = preload("res://bandlieder.gd").SONGS

var main: Node
var cache := {}            # MIDI-Note -> AudioStreamWAV
var tune := {}             # MIDI-Note -> pitch_scale (Karplus-Strong trifft nur ganze Samples, das wird hier korrigiert)
var auto := false          # v33: Fritz klimpert von selbst (kein Wunsch, kein Geld-Bonus)
var saiten := {}           # Fritz' Gitarre (saiten_bauen)
var idx := 0
var start_ms := 0
var title := ""
var playing := false
var daten := PackedInt32Array()  # Lied, wie es durchs Netz geht (für Spieler, die später dazukommen)
var lied := {}             # fertiger Satz (bandsatz.gd): Ereignisse, Schläge, Akkorde, Melodie
var beat_ms := 500         # Länge des Schlags, der gerade läuft
signal song_finished


func setup(m: Node, at: Node3D) -> void:
	main = m
	DirAccess.make_dir_recursive_absolute(DIR)
	saiten = saiten_bauen(at, 14, 12.0, 160.0)


## Stimmen für eine Gitarre an einem Knoten (Fritz, eigene Gitarre der Spieler)
func saiten_bauen(at: Node3D, n: int, weit: float, bis: float) -> Dictionary:
	var v := []
	for i in n:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = weit
		p.max_db = 0.0  # nah dran nicht lauter als 0 dB (vorher bis +3 dB = Übersteuern)
		p.max_distance = bis
		p.bus = band_bus()
		p.position = Vector3(0, 1.2, 0)
		at.add_child(p)
		v.append(p)
	return {"v": v, "i": 0}


## Update 46: schoenere Gitarre. Karplus-Strong mit weichem Anschlag (Anschlagstelle wie ein Plektrum),
## genauer Stimmung (Allpass statt pitch_scale), Holzkoerper-Resonanz und waermerem Ton.
## n >= SOFT_KEY: dunklere, weichere Variante fuer die Begleit-Akkorde.
const SOFT_KEY := 1000


const FLOETE := 2000       # Tikis Flöte: gehaltene Töne mit Schleife
const STIMME := 3000       # Rosis Gesang: gehaltene Töne mit Schleife


## [Klang, Tonhöhen-Faktor]. Fehlt der Ton noch im Vorrat, wird der nächste fertige genommen: beim Spielen wird nie gerechnet
func klang(key: int) -> Array:
	for d in 13:
		for k in [key - d, key + d]:
			if cache.has(k):
				return [cache[k], float(tune[k]) * pow(2.0, (key - k) / 12.0)]
	cache[key] = _make(key)
	tune[key] = stimmung(key)
	return [cache[key], tune[key]]


static func hz(m: int) -> float:
	return 440.0 * pow(2.0, (m - 69) / 12.0)


## Gehaltene Töne sind auf ganze Hz gebaut (damit die Schleife nahtlos ist), hier steht der kleine Rest zur genauen Stimmung
static func stimmung(key: int) -> float:
	return hz(key % 1000) / roundf(hz(key % 1000)) if key >= FLOETE else 1.0


## Flöte oder Gesang "a": 0,4 s Anblasen, dann eine Sekunde, die sich endlos wiederholt (Vibrato 5 mal pro Sekunde, geht genau auf)
static func _halteton(key: int) -> AudioStreamWAV:
	var f := roundf(hz(key % 1000))
	var gesang := key >= STIMME
	var rate := 22050
	var ober := PackedFloat32Array()  # Lautstärke der Obertöne
	for k in range(1, 13):
		if f * k > 9500.0:
			break
		var fk := f * k
		ober.append(exp(-pow((fk - 800.0) / 330.0, 2.0)) + 0.55 * exp(-pow((fk - 1200.0) / 350.0, 2.0)) + 0.18 * exp(-pow((fk - 2800.0) / 500.0, 2.0)) + 0.35 / k if gesang else [1.0, 0.22, 0.09, 0.03][k - 1] if k < 5 else 0.0)
	var energie := 0.0
	for o in ober:
		energie += o * o
	var pegel := 0.3 / sqrt(energie)
	var tiefe := f * (0.009 if gesang else 0.005) / 5.0
	var b := PackedByteArray()
	var n := int(rate * 1.4)
	b.resize(n * 2)
	var hauch := 0.0
	for i in n:
		var t := float(i) / rate
		var vib := clampf((t - 0.15) / 0.25, 0.0, 1.0)
		var ph := TAU * (f * t + tiefe * vib * sin(TAU * 5.0 * t))
		var x := 0.0
		for k in ober.size():
			if ober[k] > 0.004:
				x += ober[k] * sin(ph * (k + 1))
		hauch = lerpf(hauch, randf_range(-1.0, 1.0), 0.4)
		x = x * pegel + hauch * (0.012 if gesang else 0.03 + 0.10 * exp(-t * 22.0))
		var an := minf(1.0, t / 0.012) * (0.45 + 0.55 * minf(1.0, t / 0.07)) if gesang else minf(1.0, t / 0.045)
		b.encode_s16(i * 2, int(clampf(x * an, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = int(rate * 0.4)
	w.loop_end = n
	return w


## Erzeugt einen Ton (ohne die Caches anzufassen, darf darum auch im Hintergrund-Thread laufen)
func _make(n: int) -> AudioStreamWAV:
	if n >= FLOETE:
		return _halteton(n)
	var soft := n >= SOFT_KEY
	var m := n - SOFT_KEY if soft else n
	var f := 440.0 * pow(2.0, (m - 69) / 12.0)
	var hi := clampf((m - 50) / 34.0, 0.0, 1.0)
	var sw := lerpf(0.5, 0.12, hi)  # Saiten-Filter: hohe Toene heller, damit sie laenger klingen
	var pf := RATE / f + sw  # Leitung + Allpass - Filterverzoegerung = genau eine Schwingung
	var per := maxi(2, int(floor(pf - 0.1)))
	var frac := pf - per
	var c := (1.0 - frac) / (1.0 + frac)  # Allpass fuer den Rest-Bruchteil = saubere Stimmung
	var exc := PackedFloat32Array()
	exc.resize(per)
	var lp := 0.0
	var a := 0.45 if soft else 0.7  # weicher Anschlag = weniger Hoehen im Rauschen
	for i in per:
		lp += a * (randf_range(-1.0, 1.0) - lp)
		exc[i] = lp
	var pick := maxi(1, int(per * 0.18))  # Anschlag nah am Steg
	var buf := PackedFloat32Array()
	buf.resize(per)
	for i in per:
		buf[i] = exc[i] - 0.8 * exc[(i - pick + per) % per]
	var len := int(RATE * (2.0 if m < 55 else 1.5))
	var damp := pow(0.001, 1.0 / (f * lerpf(4.0, 3.2, hi) * (0.75 if soft else 1.0)))  # Nachklang (T60) je Tonhoehe
	var out := PackedFloat32Array()
	out.resize(len)
	var x1 := 0.0
	var y1 := 0.0
	var j := 0
	for i in len:
		var v := buf[j]
		var lv := ((1.0 - sw) * v + sw * buf[(j + 1) % per]) * damp
		var ap := c * lv + x1 - c * y1
		x1 = lv
		y1 = ap
		buf[j] = ap
		out[i] = v
		j = (j + 1) % per
	# Holzkoerper: zwei Resonanzen (Luft ~105 Hz, Decke ~210 Hz), dazu ein sanfter Tiefpass
	var r1 := _bp(105.0, 2.0)
	var r2 := _bp(210.0, 3.0)
	var s1 := [0.0, 0.0, 0.0, 0.0]
	var s2 := [0.0, 0.0, 0.0, 0.0]
	var cut := exp(-TAU * (2600.0 if soft else 5200.0) / RATE)
	var tl := 0.0
	var peak := 0.001
	for i in len:
		var x := out[i]
		var y := x + 0.35 * _bq(r1, s1, x) + 0.25 * _bq(r2, s2, x)
		tl = (1.0 - cut) * y + cut * tl
		out[i] = tl
		if i < RATE / 10:
			peak = maxf(peak, absf(tl))
	var gain := 0.55 / peak
	var b := PackedByteArray()
	b.resize(len * 2)
	for i in len:
		var env := minf(1.0, i / (RATE * 0.002)) * (1.0 if i < len - 3000 else float(len - i) / 3000.0)
		b.encode_s16(i * 2, int(clampf(out[i] * gain * env, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w


## Bandpass (RBJ, Spitze 0 dB): [b0, b2, a1, a2]
static func _bp(freq: float, q: float) -> Array:
	var w0 := TAU * freq / RATE
	var al := sin(w0) / (2.0 * q)
	var a0 := 1.0 + al
	return [al / a0, -al / a0, -2.0 * cos(w0) / a0, (1.0 - al) / a0]


static func _bq(k: Array, st: Array, x: float) -> float:
	var y: float = k[0] * x + k[1] * st[1] - k[2] * st[2] - k[3] * st[3]
	st[1] = st[0]
	st[0] = x
	st[3] = st[2]
	st[2] = y
	return y


signal ton_an(wer: int, n: int, dauer: int, m: int)  # ein Ton oder Schlag: bandspiel.gd macht Klang und Bewegung daraus
signal los_gehts                                     # neues Lied: bandspiel.gd legt die Hand-Listen an


## Gitarre zupfen. weich = Akkord-Ton (dunkler), sonst Melodie. Jeder Ton klingt so lange, wie er dauert, dann dämpft ihn die Hand
func zupfe(s: Dictionary, n: int, weich: bool, db: float, dauer: int) -> void:
	if s.is_empty():
		return
	n = SATZ.in_lage(n, 40, 79 if weich else 88)
	var k := klang(n + SOFT_KEY if weich else n)
	s.i = (int(s.i) + 1) % (s.v as Array).size()
	halte(s.v[s.i], k[0], k[1], db, dauer + 180, 260)


var _halt := []  # [Stimme, Ende ms, dB, Ausklingen ms]


## Ton starten und nach dauer ms weich ausblenden (Zupfer, Flöte, Gesang, Bass: niemand klingt in den nächsten Akkord hinein)
func halte(p: AudioStreamPlayer3D, st: AudioStream, hoehe: float, db: float, dauer: int, aus := 90) -> void:
	for i in range(_halt.size() - 1, -1, -1):
		if _halt[i][0] == p:
			_halt.remove_at(i)
	p.stream = st
	p.pitch_scale = hoehe
	p.volume_db = db
	p.play()
	_halt.append([p, Time.get_ticks_msec() + dauer, db, aus])


func _halt_tick() -> void:
	var now := Time.get_ticks_msec()
	for i in range(_halt.size() - 1, -1, -1):
		var h: Array = _halt[i]
		if not is_instance_valid(h[0]):
			_halt.remove_at(i)
		elif now > h[1]:
			var rest: float = 1.0 - float(now - h[1]) / h[3]
			if rest <= 0.0 or not h[0].playing:
				h[0].stop()
				_halt.remove_at(i)
			else:
				h[0].volume_db = h[2] + linear_to_db(rest)


## Eine Stimme jetzt ausklingen lassen
func dampfe(p: AudioStreamPlayer3D) -> void:
	for h in _halt:
		if h[0] == p:
			h[1] = mini(h[1], Time.get_ticks_msec())


## Alle Töne jetzt ausklingen lassen
func stille() -> void:
	for h in _halt:
		h[1] = mini(h[1], Time.get_ticks_msec())


## Ein Bus fuer die ganze Band (Gitarre, Bass, Trommeln, Floete, Gesang): Kompressor gleicht die Lautstaerke aus,
## der Begrenzer dahinter verhindert Uebersteuern, wenn alle gleichzeitig spielen
static func band_bus() -> String:
	if AudioServer.get_bus_index("Band") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Band")
		AudioServer.set_bus_send(i, "Master")
		var comp := AudioEffectCompressor.new()
		comp.threshold = -14.0
		comp.ratio = 3.0
		comp.attack_us = 8000.0
		comp.release_ms = 180.0
		AudioServer.add_bus_effect(i, comp)
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(i, lim)
	return "Band"


## Alle Gitarrentoene vorab im Hintergrund erzeugen (ein Ton dauert ~40 ms), damit beim Spielen nichts ruckelt
## [von, bis, Art, Schritt]: Flöte und Gesang nur jeden dritten Ton (klang() verstimmt den nächsten höchstens um einen Halbton)
const WARM_LIST := [[45, 75, SOFT_KEY, 6], [57, 81, STIMME, 3], [63, 93, FLOETE, 3], [40, 79, SOFT_KEY, 1], [48, 88, 0, 1]]
var _warm := 0
var _warm_task := -1
var _warm_key := 0
var _warm_out: AudioStreamWAV


func _warm_tick() -> void:
	if _warm_task >= 0:
		if not WorkerThreadPool.is_task_completed(_warm_task):
			return
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -1
		if not cache.has(_warm_key) and _warm_out:
			cache[_warm_key] = _warm_out
			tune[_warm_key] = stimmung(_warm_key)
		_warm += 1
	var i := _warm
	for r in WARM_LIST:
		var cnt: int = (r[1] - r[0]) / r[3] + 1
		if i < cnt:
			_warm_key = r[0] + i * r[3] + r[2]
			if cache.has(_warm_key):
				_warm += 1
				return
			_warm_task = WorkerThreadPool.add_task(func(): _warm_out = _make(_warm_key))
			return
		i -= cnt


# ---------------------------------------------------------------- Uhr und Ablauf

const VIEL := 2400  # ab so vielen Zahlen rechnet ein Hintergrund-Faden den Satz, damit nichts ruckelt
var _satz_faden := -1
var _satz_neu := {}
var _dran := {}     # wer -> Strecke, in der er spielt (Index in lied.aktiv)
var _s_i := 0       # Schlag, der gerade läuft


## ab: so viele ms ist das Lied schon alt (später dazugekommen)
func play(t: String, data: PackedInt32Array, is_auto := false, ab := 0) -> void:
	_satz_fertig(true)
	stille()
	title = t
	daten = data
	lied = {}
	var viel := data.size() > VIEL and DisplayServer.get_name() != "headless"  # ohne Bild (Selbsttest, Server) gleich rechnen
	start_ms = Time.get_ticks_msec() + ((1200 if viel else 300) if ab == 0 else -ab)  # mittendrin: im selben Takt wie die anderen
	if main.funktionen and ab == 0 and not is_auto:
		main.funktionen.bandheld.neues_lied()
	if ab == 0 and main.funktionen and not main.funktionen.bandheld.wer.is_empty():  # Update 184: an der Notenbahn sieht man die ersten Noten kommen
		start_ms += main.funktionen.bandheld.VORLAUF
	playing = data.size() >= 9
	auto = is_auto and playing
	if not playing:
		return
	if viel:
		_satz_faden = WorkerThreadPool.add_task(func(): _satz_neu = SATZ.satz(data))
	else:
		_lied_da(SATZ.satz(data))


func _satz_fertig(wegwerfen := false) -> void:
	if _satz_faden < 0 or not (wegwerfen or WorkerThreadPool.is_task_completed(_satz_faden)):
		return
	WorkerThreadPool.wait_for_task_completion(_satz_faden)
	_satz_faden = -1
	if not wegwerfen:
		_lied_da(_satz_neu)


func _lied_da(l: Dictionary) -> void:
	lied = l
	idx = 0
	_s_i = 0
	_dran = {}
	beat_ms = maxi(150, lied.schlag[1]) if lied.schlag.size() > 1 else 500
	playing = lied.ev.size() > 0
	los_gehts.emit()


## Lied-Zeit in ms
func jetzt() -> int:
	return Time.get_ticks_msec() - start_ms


## Schlag-Zähler mit Nachkomma: 12.5 = mitten im 13. Schlag. Damit wippt und nickt die ganze Band zusammen
func puls() -> float:
	if lied.is_empty() or lied.schlag.is_empty():
		return Time.get_ticks_msec() / 520.0
	var s: PackedInt32Array = lied.schlag
	return _s_i + clampf(float(jetzt() - s[_s_i * 4]) / s[_s_i * 4 + 1], 0.0, 1.0)


## Hat dieser Musiker in dieser Stelle etwas zu spielen? (sonst setzt er sichtbar aus)
func dran(wer: int) -> bool:
	if not playing or lied.is_empty():
		return false
	var ab: PackedInt32Array = lied.aktiv[wer]
	var i: int = _dran.get(wer, 0)
	var now := jetzt()
	while i + 1 < ab.size() and ab[i + 1] + 300 < now:
		i += 2
	_dran[wer] = i
	return i + 1 < ab.size() and ab[i] - 700 < now


## [Grundton, Terz, Quinte] des Akkords, der zur Lied-Zeit ms klingt
func akkord(ms: int) -> Array:
	if lied.is_empty() or lied.akk.is_empty():
		return [0, 4, 7]
	var i: int = SATZ.schlag_nr(lied.schlag, ms + 5) * 3
	return [lied.akk[i], lied.akk[i + 1], lied.akk[i + 2]]


func stop() -> void:
	_satz_fertig(true)
	stille()
	playing = false
	title = ""
	lied = {}


func _process(_delta: float) -> void:
	_warm_tick()
	_satz_fertig()
	_halt_tick()
	if not playing or lied.is_empty():
		return
	var now := jetzt()
	var s: PackedInt32Array = lied.schlag
	while _s_i * 4 + 4 < s.size() and s[_s_i * 4 + 4] <= now:
		_s_i += 1
		beat_ms = maxi(150, s[_s_i * 4 + 1])
	var ev: PackedInt32Array = lied.ev
	while idx < ev.size() and ev[idx] <= now:
		if now - ev[idx] < 250:  # verpasste Töne (Ruckler) nicht alle auf einmal spielen
			ton_an.emit(ev[idx + 1], ev[idx + 2], ev[idx + 3], ev[idx + 4])
		idx += SATZ.FELD
	if idx >= ev.size() and now > int(lied.ende) + 1200:
		playing = false
		if auto:
			auto = false  # Fritz' eigenes Geklimper: kein Wunsch zu Ende
			title = ""
			return
		song_finished.emit()


# ---------------------------------------------------------------- Lieder einlesen

## Text-Format: "NoteOktave-Dauer" oder "MIDI-Nummer-Dauer", Dauer in Schlägen (Viertel), R = Pause. Ohne Dauer = 1 Schlag.
## Für ganze Sätze dazu: "@Stimme:Instrument" (neue Stimme ab Schlag 0, Stimme 9 = Schlagzeug), "%Zähler:Schlag" (Takt in Vierteln, Länge
## eines Schlags), "!Anschlag", "Z-Dauer" (Uhr zurück), "~" hinter der Note (Uhr bleibt stehen, der nächste Ton klingt dazu)
static func text_notes(txt: String, bpm: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var beat := 60000.0 / bpm
	var t := 0.0
	var ende := 0.0
	var names := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
	var takt := 4.0
	var schlag := 1.0
	var stimme := 0
	var prog := 0
	var vel := 0
	for tok in txt.split(" ", false):
		match tok[0]:
			"@":
				stimme = int(tok.substr(1).get_slice(":", 0))
				prog = int(tok.get_slice(":", 1))
				t = 0.0
				continue
			"%":
				takt = maxf(1.0, float(tok.substr(1).get_slice(":", 0)))
				schlag = maxf(0.5, float(tok.get_slice(":", 1)))
				continue
			"!":
				vel = clampi(int(tok.substr(1)), 1, 127)
				continue
		var parts := tok.trim_suffix("~").split("-")
		var dur := float(parts[1]) if parts.size() > 1 else 1.0
		var nm := parts[0]
		if nm == "Z":
			t = maxf(0.0, t - dur)
			continue
		var note := int(nm) if nm.is_valid_int() else -1
		if names.has(nm[0]):
			note = names[nm[0]]
			var rest := nm.substr(1)
			if rest.begins_with("#"):
				note += 1
				rest = rest.substr(1)
			elif rest.begins_with("b"):
				note -= 1
				rest = rest.substr(1)
			note += 12 * (int(rest) + 1)
		if note >= 0:
			var w := note if vel == 0 and stimme == 0 and prog == 0 else SATZ.wort(note, stimme % 9, prog, vel if vel > 0 else 96, stimme == 9)
			out.append_array([w, int(t * beat), int(dur * beat * 0.9)])
			ende = maxf(ende, t + dur)
		if not tok.ends_with("~"):
			t += dur
			ende = maxf(ende, t)
	var je := maxi(1, roundi(takt / schlag))
	for k in ceili(ende / schlag - 0.01):  # erster Ton auf der Eins
		out.append_array([SATZ.META | int(k % je == 0) | (2 if schlag == 1.5 else 0), int(k * schlag * beat), int(schlag * beat)])
	return out


## Alle eigenen/geladenen MIDI-Dateien: [[Titel, Pfad], ...]
func own_songs() -> Array:
	var out := []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		var lf := f.to_lower()
		if lf.ends_with(".mid") or lf.ends_with(".midi"):
			out.append([f.get_basename().replace("_", " "), DIR + f])
	out.sort_custom(func(a, c): return a[0] < c[0])
	return out


func load_file(path: String) -> PackedInt32Array:
	return SATZ.lesen(FileAccess.get_file_as_bytes(path))


## Datei ins Spielfenster gezogen: MIDI (Fritz spielt) oder MP3/OGG (Radio) in den Lieder-Ordner kopieren
func import_files(files: PackedStringArray) -> Array:
	var added := []
	for f in files:
		var lf := f.to_lower()
		var audio := lf.ends_with(".mp3") or lf.ends_with(".ogg")
		if not (audio or lf.ends_with(".mid") or lf.ends_with(".midi")):
			continue
		var b := FileAccess.get_file_as_bytes(f)
		if not audio and SATZ.lesen(b).size() < 9:
			continue
		var fa := FileAccess.open(DIR + f.get_file(), FileAccess.WRITE)
		if fa:
			fa.store_buffer(b)
			fa.close()
			added.append(f.get_file().get_basename())
	return added


# ---------------------------------------------------------------- Online-Bibliothek

var lib: Array = []        # [{"t": Titel, "f": Datei}]
var lib_state := ""        # "", "laedt", "ok", "fehler"
signal lib_changed


func fetch_library() -> void:
	if lib_state == "laedt":
		return
	if PLATTFORM.steam():
		var da = JSON.parse_string(FileAccess.get_file_as_string(LIB_STEAM + "index.json"))
		lib = da if da is Array else []
		lib_state = "ok" if da is Array else "fehler"
		lib_changed.emit.call_deferred()
		return
	lib_state = "laedt"
	var h := HTTPRequest.new()
	add_child(h)
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free()
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			var j = JSON.parse_string(body.get_string_from_utf8())
			if j is Array:
				lib = j
				lib_state = "ok"
				lib_changed.emit()
				return
		lib_state = "fehler"
		lib_changed.emit())
	if h.request(LIB_URL + "index.json") != OK:
		lib_state = "fehler"


func has_file(f: String) -> bool:
	return FileAccess.file_exists(DIR + f)


func download(entry: Dictionary) -> void:
	var f: String = str(entry.get("f", "")).get_file()
	if f == "" or not (f.ends_with(".mid")):
		return
	if PLATTFORM.steam():
		var ziel := FileAccess.open(DIR + f, FileAccess.WRITE)
		if ziel:
			ziel.store_buffer(FileAccess.get_file_as_bytes(LIB_STEAM + f))
			ziel.close()
		lib_changed.emit.call_deferred()
		return
	var h := HTTPRequest.new()
	add_child(h)
	h.download_file = DIR + f
	h.request_completed.connect(func(res, code, _hd, _body):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			DirAccess.remove_absolute(DIR + f)
		lib_changed.emit())
	h.request(LIB_URL + f)


# ---------------------------------------------------------------- Radio (eigene MP3/OGG)
## Spielt eigene Musikdateien ab. Fuer alle: der Host sagt den Dateinamen an, jeder, der die
## gleiche Datei im Lieder-Ordner hat, hoert mit (Musik wird nicht uebers Netz geschickt).
var radio: AudioStreamPlayer3D  # Update 106: Ton kommt aus dem Radio auf dem Baumstumpf im Camp
var radio_file := ""


func radio_files() -> Array:
	var out := []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		var lf := f.to_lower()
		if lf.ends_with(".mp3") or lf.ends_with(".ogg"):
			out.append(f)
	out.sort()
	return out


func radio_play(f: String, offset := 0.0) -> bool:
	if radio == null:
		radio = AudioStreamPlayer3D.new()
		radio.unit_size = 14.0  # das ganze Camp hört mit, im Wald wird es leiser
		radio.max_distance = 160.0
		radio.max_db = 0.0
		add_child(radio)
		radio.global_position = main.RADIO_POS + Vector3(0, 1.3, 0)
		radio.finished.connect(func(): radio_file = "")
		radio.bus = radio_bus()
	radio_stop()
	var path := DIR + f.get_file()
	if not FileAccess.file_exists(path):
		return false
	var st: AudioStream = AudioStreamMP3.load_from_file(path) if f.to_lower().ends_with(".mp3") else AudioStreamOggVorbis.load_from_file(path)
	if st == null:
		return false
	radio.stream = st
	radio.volume_db = -40.0
	radio.create_tween().tween_property(radio, "volume_db", -2.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	radio.play(offset if offset > 0.0 and offset < st.get_length() - 1.0 else 0.0)  # Update 41: spaet dazugekommen = mitten im Lied
	radio_file = f.get_file()
	return true


## Update 45: eigener Bus mit Spektrum-Analyse, damit die Band die Schlaege im Radio hoert
static func radio_bus() -> String:
	if AudioServer.get_bus_index("Radio") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Radio")
		AudioServer.set_bus_send(i, "Master")
		AudioServer.add_bus_effect(i, AudioEffectSpectrumAnalyzer.new())
	return "Radio"


## Lautstaerke der tiefen Toene (Bass-Drum) im Radio gerade jetzt, 0 wenn nichts laeuft
func radio_bass() -> float:
	var i := AudioServer.get_bus_index("Radio")
	if i < 0 or radio == null or not radio.playing:
		return 0.0
	var fx := AudioServer.get_bus_effect_instance(i, 0) as AudioEffectSpectrumAnalyzerInstance
	return fx.get_magnitude_for_frequency_range(40.0, 160.0).length() if fx else 0.0


func radio_stop() -> void:
	if radio:
		radio.stop()
	radio_file = ""


func _exit_tree() -> void:
	_satz_fertig(true)
	if _warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -1
