extends Node
## v17: Fritz' Jukebox. Spielt Melodien als gezupfte Gitarre (Karplus-Strong, im Spiel erzeugt).
## Lieder: eingebaute (gemeinfreie) Melodien als Text, eigene MIDI-Dateien in user://lieder/,
## und eine Online-Bibliothek (lieder/index.json im GitHub-Repo), die mit 1 Klick geladen wird.

const LIB_URL := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/lieder/"
const DIR := "user://lieder/"
const MAX_NOTES := 2500
const RATE := 32000

## Text-Format: "NoteOktave-Dauer", Dauer in Schlaegen (Viertel), R = Pause. Ohne Dauer = 1 Schlag.
const SONGS := [
	{"t": "Alle meine Entchen", "bpm": 150, "n": "C4 D4 E4 F4 G4-2 G4-2 A4 A4 A4 A4 G4-4 A4 A4 A4 A4 G4-4 F4 F4 F4 F4 E4-2 E4-2 D4 D4 D4 D4 C4-4"},
	{"t": "Bruder Jakob", "bpm": 130, "n": "C4 D4 E4 C4 C4 D4 E4 C4 E4 F4 G4-2 E4 F4 G4-2 G4-0.5 A4-0.5 G4-0.5 F4-0.5 E4 C4 G4-0.5 A4-0.5 G4-0.5 F4-0.5 E4 C4 C4 G3 C4-2 C4 G3 C4-2"},
	{"t": "Ode an die Freude", "bpm": 140, "n": "E4 E4 F4 G4 G4 F4 E4 D4 C4 C4 D4 E4 E4-1.5 D4-0.5 D4-2 E4 E4 F4 G4 G4 F4 E4 D4 C4 C4 D4 E4 D4-1.5 C4-0.5 C4-2 D4 D4 E4 C4 D4 E4-0.5 F4-0.5 E4 C4 D4 E4-0.5 F4-0.5 E4 D4 C4 D4 G3-2 E4 E4 F4 G4 G4 F4 E4 D4 C4 C4 D4 E4 D4-1.5 C4-0.5 C4-2"},
	{"t": "When the Saints", "bpm": 170, "n": "R C4 E4 F4 G4-4 R C4 E4 F4 G4-4 R C4 E4 F4 G4-2 E4-2 C4-2 E4-2 D4-4 R E4 D4 C4-3 C4 E4-2 G4-2 G4 F4-3 R E4 F4 G4-2 E4-2 C4-2 D4-2 C4-4"},
	{"t": "Drunken Sailor", "bpm": 150, "n": "A4-0.5 A4-0.5 A4-0.5 A4-0.5 A4-0.5 D4-0.5 F4-0.5 A4-0.5 G4-0.5 G4-0.5 G4-0.5 G4-0.5 G4-0.5 C4-0.5 E4-0.5 G4-0.5 A4-0.5 A4-0.5 A4-0.5 A4-0.5 A4-0.5 B4-0.5 C5-0.5 D5-0.5 C5-0.5 A4-0.5 G4-0.5 E4-0.5 D4-2 A4 A4 A4-0.5 A4-0.5 D4-0.5 F4-0.5 A4 G4 G4 G4-0.5 G4-0.5 C4-0.5 E4-0.5 G4 A4 A4 A4-0.5 A4-0.5 B4-0.5 C5-0.5 D5 C5-0.5 A4-0.5 G4-0.5 E4-0.5 D4-2"},
	{"t": "Dschungel-Blues (Fritz)", "bpm": 110, "n": "A3-0.5 C4-0.5 D4-0.5 D#4-0.5 E4 G4 A4-2 G4-0.5 E4-0.5 D4 C4-0.5 A3-1.5 R A3-0.5 C4-0.5 D4-0.5 D#4-0.5 E4 G4 C5-1.5 A4-0.5 G4 E4 D4-0.5 C4-0.5 A3-2 E4-0.5 G4-0.5 A4 A4-0.5 G4-0.5 E4 D4-0.5 C4-0.5 D4 E4-2 A3-0.5 C4-0.5 D4-0.5 D#4-0.5 E4 D4-0.5 C4-0.5 A3-3"},
]

var main: Node
var cache := {}            # MIDI-Note -> AudioStreamWAV
var tune := {}             # MIDI-Note -> pitch_scale (Karplus-Strong trifft nur ganze Samples, das wird hier korrigiert)
var auto := false          # v33: Fritz klimpert von selbst (kein Wunsch, kein Geld-Bonus)
var voices: Array = []
var voice_i := 0
var notes := PackedInt32Array()  # [note, start_ms, dur_ms] * n
var idx := 0
var start_ms := 0
var title := ""
var playing := false
signal song_finished


func setup(m: Node, at: Node3D) -> void:
	main = m
	DirAccess.make_dir_recursive_absolute(DIR)
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 12.0
		p.max_db = 0.0  # nah dran nicht lauter als 0 dB (vorher bis +3 dB = Uebersteuern)
		p.max_distance = 160.0
		p.bus = band_bus()
		p.position = Vector3(0, 1.2, 0)
		at.add_child(p)
		voices.append(p)


## Update 46: schoenere Gitarre. Karplus-Strong mit weichem Anschlag (Anschlagstelle wie ein Plektrum),
## genauer Stimmung (Allpass statt pitch_scale), Holzkoerper-Resonanz und waermerem Ton.
## n >= SOFT_KEY: dunklere, weichere Variante fuer die Begleit-Akkorde.
const SOFT_KEY := 1000


func _note_stream(n: int) -> AudioStreamWAV:
	if not cache.has(n):
		cache[n] = _make(n)
		tune[n] = 1.0
	return cache[n]


## Erzeugt einen Ton (ohne die Caches anzufassen, darf darum auch im Hintergrund-Thread laufen)
func _make(n: int) -> AudioStreamWAV:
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


signal note_on(n: int)  # Update 41: der Affen-Trommler spielt mit


func _pluck(n: int) -> void:
	note_on.emit(n)
	if voices.is_empty() or float(main.cfg.sfx) <= 0.0:
		return
	var up := n >= ACC2  # Aufschlag: nur die hohen Saiten, leiser
	var soft := n >= ACC
	n = n % ACC
	while n < 36:  # ausserhalb des Gitarrenbereichs: um Oktaven verschieben (Klemmen gaebe einen falschen Ton)
		n += 12
	while n > 88:
		n -= 12
	var p: AudioStreamPlayer3D
	if soft:
		# Update 47: jede Saite hat eine eigene Stimme. Neuer Anschlag stoppt den alten Ton auf derselben Saite,
		# so stapeln sich die Akkorde nicht zu Matsch.
		var now := Time.get_ticks_msec()
		_str_i = 0 if now - _str_last > 40 else _str_i + 1
		_str_last = now
		p = voices[clampi(4 - _str_i if up else _str_i, 0, 4)]
	elif harmonized:
		_mel_i = 1 - _mel_i  # einstimmige Melodie: hoechstens zwei Toene klingen gleichzeitig
		p = voices[5 + _mel_i]
	else:
		p = voices[7 + voice_i % (voices.size() - 7)]  # eigene mehrstimmige Lieder
		voice_i += 1
	var key := n + SOFT_KEY if soft else n
	p.stream = _note_stream(key)
	p.pitch_scale = tune[key]
	p.volume_db = (-14.0 if up else (-10.0 if soft else -5.0)) + linear_to_db(float(main.cfg.sfx) / 100.0)  # Akkorde lauter, Fritz ist der Star
	p.play()


var _str_i := 0
var _str_last := 0
var _mel_i := 0
var harmonized := false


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
const WARM_LIST := [[40, 71, SOFT_KEY], [48, 88, 0]]  # Akkorde (weich), Melodie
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
			tune[_warm_key] = 1.0
		_warm += 1
	var i := _warm
	for r in WARM_LIST:
		var cnt: int = r[1] - r[0] + 1
		if i < cnt:
			_warm_key = r[0] + i + r[2]
			if cache.has(_warm_key):
				_warm += 1
				return
			_warm_task = WorkerThreadPool.add_task(func(): _warm_out = _make(_warm_key))
			return
		i -= cnt


var beat_ms := 500  # Update 45: Schlaglaenge fuer die Band (Bongo, Rasseln)
var bar_ms := 2000  # Taktlaenge: dieselbe Zahl fuer Akkorde, Bass und Trommeln (gemeinsame Uhr)
var chords := PackedInt32Array()  # Akkord-Zeitleiste: [start_ms, Grundton 0..11] * n
var _step := -1
signal step(s: int)  # jedes Achtel, aus demselben "jetzt" wie die Gitarrentoene (Bass, Trommeln, Rassel haengen dran)


func play(t: String, data: PackedInt32Array, is_auto := false) -> void:
	title = t
	bar_ms = _bar_ms(data)
	beat_ms = maxi(150, bar_ms / 4)
	harmonized = data.size() >= 12 and _mono(data)
	notes = harmonize(data)
	chords = chord_track(notes, bar_ms)
	idx = 0
	_step = -1
	start_ms = Time.get_ticks_msec() + 300
	playing = notes.size() >= 3
	auto = is_auto and playing


## Akkord-Zeitleiste aus den fertigen Noten: Grundton = tiefster Ton jedes Gitarren-Anschlags.
## Mehrstimmige Lieder ohne Begleitung: tiefster Ton am Taktanfang. So haengt der Bass nicht mehr davon ab,
## ob die Gitarre im selben Bild schon angeschlagen hat (vorher spielte er auf jedem Akkordwechsel den alten Grundton).
static func chord_track(nt: PackedInt32Array, bar: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var last_t := -1000
	for i in nt.size() / 3:
		var n: int = nt[i * 3]
		var t: int = nt[i * 3 + 1]
		if n >= ACC and n < ACC2:
			if t - last_t > 60:  # erste Saite eines Anschlags = Grundton
				out.append_array([t, (n - ACC) % 12])
			last_t = t
	if not out.is_empty() or nt.size() < 3:
		return out
	var end: int = nt[nt.size() - 2] + nt[nt.size() - 1]
	var t0 := 0
	var j0 := 0
	while t0 < end:
		var low := 999
		while j0 < nt.size() / 3 and nt[j0 * 3 + 1] < t0 - 4000:
			j0 += 1  # shortcut: Toene, die laenger als 4 s vor dem Takt beginnen, zaehlen nicht mehr (spart Zeit bei grossen MIDIs)
		for i in range(j0, nt.size() / 3):
			var s: int = nt[i * 3 + 1]
			if s > t0 + bar / 4:
				break
			if s + nt[i * 3 + 2] > t0 and nt[i * 3] < low:
				low = nt[i * 3]
		if low < 999:
			out.append_array([t0, low % 12])
		t0 += bar
	return out


## Grundton des Akkords, der zur Lied-Zeit ms klingt (vor dem ersten Akkord: der erste)
func chord_at(ms: int) -> int:
	if chords.is_empty():
		return 0
	var r: int = chords[1]
	for i in chords.size() / 2:
		if chords[i * 2] > ms + 5:
			break
		r = chords[i * 2 + 1]
	return r


## Lied-Zeit eines Achtels auf der gemeinsamen Uhr
func step_ms(s: int) -> int:
	return s * bar_ms / 8


# ---------------------------------------------------------------- v33: Begleitung mit echten Akkorden

const ACC := 128  # Begleit-Noten werden mit +128 markiert und leiser gespielt
const ACC2 := 256  # Update 46: Aufschlag beim Akkord (nur hohe Saiten, noch leiser)
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
## Stufen der Dur-Tonleiter, die Fritz als Akkord greift: I, ii, iii, IV, V, vi
const DEGREES := [[0, 4, 7], [2, 5, 9], [4, 7, 11], [5, 9, 0], [7, 11, 2], [9, 0, 4]]


## Einstimmige Melodie -> Melodie + Gitarren-Akkorde. Tonart und Akkord pro Takt werden aus den Melodie-Toenen
## bestimmt, also nur Toene, die zur Melodie passen. Mehrstimmige Lieder (eigene MIDIs) bleiben wie sie sind.
static func harmonize(data: PackedInt32Array) -> PackedInt32Array:
	var n := data.size() / 3
	if n < 4 or not _mono(data):
		return data
	var key := _key_of(data)
	var bar := _bar_ms(data)
	var out := PackedInt32Array(data)
	var end: int = data[(n - 1) * 3 + 1] + data[(n - 1) * 3 + 2]
	var t := 0
	var prev := -1
	var home := 0  # Grundakkord: der Akkord, dessen Grundton der Schlusston ist (Moll-Lieder enden auf vi)
	for d in DEGREES.size():
		if (data[(n - 1) * 3] - key) % 12 == DEGREES[d][0] and d in [0, 5, 1]:
			home = d
	while t < end:
		var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		for i in n:
			var s: int = data[i * 3 + 1]
			var e: int = s + data[i * 3 + 2]
			var ov := mini(e, t + bar) - maxi(s, t)
			if ov > 0:
				w[(data[i * 3] - key) % 12] += ov * (1.6 if s >= t and s < t + bar / 4 else 1.0)  # Taktanfang zaehlt mehr
		var best := 0
		var best_sc := -1.0
		for d in DEGREES.size():
			var sc := 0.0
			for pc in DEGREES[d]:
				sc += w[pc]
			sc += (0.15 * bar if d in [0, 3, 4] else 0.0) + (0.1 * bar if d == prev else 0.0)  # Hauptakkorde bevorzugt, ruhig wechseln
			if t == 0 or t + bar >= end:
				sc += 0.5 * bar if d == home else 0.0  # Anfang und Schluss auf dem Grundakkord
			if sc > best_sc:
				best_sc = sc
				best = d
		prev = best
		_strum(out, key, DEGREES[best], t, bar)
		t += bar
	var arr := []
	for i in out.size() / 3:
		arr.append([out[i * 3], out[i * 3 + 1], out[i * 3 + 2]])
	arr.sort_custom(func(a, c): return a[1] < c[1])
	var res := PackedInt32Array()
	for a in arr.slice(0, MAX_NOTES * 2):
		res.append_array(a)
	return res


## Update 46: Akkorde wie auf einer echten Gitarre: Griff mit 5 Saiten (Grundton E2..D#3, Quinte, Oktave, Terz,
## Quinte) und ruhigem Schlagmuster: Abschlag auf 1 und 3, leiser Aufschlag am Taktende. Abschlag von tief nach hoch ueber alle Saiten,
## Aufschlag von hoch nach tief nur ueber die drei hohen Saiten.
const STRUM := [1, 0, 0, 0, 1, 0, 0, 2]  # Achtel: 0 Pause, 1 Abschlag, 2 Aufschlag (Update 47: ruhiger)


static func _strum(out: PackedInt32Array, key: int, chord: Array, t: int, bar: int) -> void:
	var r: int = 40 + ((key + chord[0] - 40) % 12 + 12) % 12
	var third: int = (int(chord[1]) - int(chord[0]) + 12) % 12
	var shape := [r, r + 7, r + 12, r + 12 + third, r + 19]
	var e8 := bar / 8
	for k in 8:
		var t0 := t + k * bar / 8  # genau auf dem Achtel-Raster der Trommeln (step_ms), ohne Rundungs-Drift
		if STRUM[k] == 1:
			for i in shape.size():
				out.append_array([ACC + shape[i], t0 + 12 * i, e8 * 2])
		elif STRUM[k] == 2:
			for i in 3:
				out.append_array([ACC2 + shape[4 - i], t0 + 10 * i, e8])


static func _mono(data: PackedInt32Array) -> bool:
	var over := 0
	for i in range(1, data.size() / 3):
		if data[i * 3 + 1] < data[(i - 1) * 3 + 1] + data[(i - 1) * 3 + 2] - 40:
			over += 1
	return over * 10 < data.size() / 3


## Dur-Tonart mit den meisten passenden Melodie-Toenen (Moll-Lieder landen auf ihrer Paralleltonart, das passt)
static func _key_of(data: PackedInt32Array) -> int:
	var best := 0
	var best_sc := -1.0
	for k in 12:
		var sc := 0.0
		for i in data.size() / 3:
			if (data[i * 3] - k + 120) % 12 in MAJOR:
				sc += data[i * 3 + 2]
		sc += 0.001 * (12 - k)
		var last: int = data[data.size() - 3]
		if (last - k + 120) % 12 in [0, 9]:
			sc *= 1.01  # Schlusston = Grundton (Dur) oder Moll-Grundton
		if sc > best_sc:
			best_sc = sc
			best = k
	return best


## Taktlaenge: 4 typische Notenabstaende, auf 1,2 bis 3 Sekunden begrenzt
static func _bar_ms(data: PackedInt32Array) -> int:
	var gaps := []
	for i in range(1, data.size() / 3):
		var g: int = data[i * 3 + 1] - data[(i - 1) * 3 + 1]
		if g > 60:
			gaps.append(g)
	if gaps.is_empty():
		return 2000
	gaps.sort()
	var beat: int = gaps[gaps.size() / 2]
	var bar := beat * 4
	while bar < 1200:
		bar *= 2
	while bar > 3000:
		bar /= 2
	return bar


func stop() -> void:
	playing = false
	title = ""


func _process(_delta: float) -> void:
	_warm_tick()
	if not playing:
		return
	var now := Time.get_ticks_msec() - start_ms
	while idx * 3 + 2 < notes.size() and notes[idx * 3 + 1] <= now:
		if now - notes[idx * 3 + 1] < 250:  # verpasste Noten (Ruckler) nicht alle auf einmal spielen
			_pluck(notes[idx * 3])
		idx += 1
	var s := now * 8 / bar_ms if now >= 0 else -1  # gemeinsame Uhr: Achtel im selben Bild wie die Gitarre
	if s >= 0 and s != _step:
		_step = s
		step.emit(s)
	if idx * 3 + 2 >= notes.size() and now > _length() + 1200:
		playing = false
		if auto:
			auto = false  # Fritz' eigenes Geklimper: kein Wunsch zu Ende
			title = ""
			return
		song_finished.emit()


func _length() -> int:
	if notes.size() < 3:
		return 0
	return notes[notes.size() - 2] + notes[notes.size() - 1]


func length_s() -> int:
	return _length() / 1000


# ---------------------------------------------------------------- Lieder einlesen

static func text_notes(txt: String, bpm: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var beat := 60000.0 / bpm
	var t := 0.0
	var names := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
	for tok in txt.split(" ", false):
		var parts := tok.split("-")
		var dur := float(parts[1]) if parts.size() > 1 else 1.0
		var nm := parts[0]
		if nm != "R" and names.has(nm[0]):
			var semi: int = names[nm[0]]
			var rest := nm.substr(1)
			if rest.begins_with("#"):
				semi += 1
				rest = rest.substr(1)
			elif rest.begins_with("b"):
				semi -= 1
				rest = rest.substr(1)
			out.append_array([12 * (int(rest) + 1) + semi, int(t), int(dur * beat * 0.9)])
		t += dur * beat
	return out


static func _vlq(b: PackedByteArray, pos: Array) -> int:
	var v := 0
	while pos[0] < b.size():
		var c := b[pos[0]]
		pos[0] += 1
		v = (v << 7) | (c & 0x7f)
		if c & 0x80 == 0:
			break
	return v


static func _be(b: PackedByteArray, at: int, n: int) -> int:
	var v := 0
	for i in n:
		v = (v << 8) | b[at + i]
	return v


## Standard-MIDI-Datei (Format 0/1) -> Noten. Schlagzeug (Kanal 10) wird weggelassen.
static func parse_midi(b: PackedByteArray) -> PackedInt32Array:
	if b.size() < 14 or b.slice(0, 4).get_string_from_ascii() != "MThd":
		return PackedInt32Array()
	var ntrk := _be(b, 10, 2)
	var div := _be(b, 12, 2)
	if div & 0x8000:
		return PackedInt32Array()  # SMPTE-Zeit: selten, nicht unterstuetzt
	var tempos := [[0, 500000]]  # [tick, Mikrosekunden pro Viertel]
	var evs := []  # [tick, note, on]
	var pos := 14
	for tr in ntrk:
		if pos + 8 > b.size() or b.slice(pos, pos + 4).get_string_from_ascii() != "MTrk":
			break
		var tl := _be(b, pos + 4, 4)
		var p := [pos + 8]
		var end := mini(pos + 8 + tl, b.size())
		var tick := 0
		var status := 0
		while p[0] < end:
			tick += _vlq(b, p)
			if p[0] >= end:
				break
			var c := b[p[0]]
			if c & 0x80:
				status = c
				p[0] += 1
			if status == 0xFF:
				var typ := b[p[0]]
				p[0] += 1
				var ln := _vlq(b, p)
				if typ == 0x51 and ln == 3:
					tempos.append([tick, _be(b, p[0], 3)])
				p[0] += ln
				status = 0
			elif status == 0xF0 or status == 0xF7:
				p[0] += _vlq(b, p)
				status = 0
			else:
				var hi := status & 0xF0
				var ch := status & 0x0F
				if hi == 0x80 or hi == 0x90:
					var note := b[p[0]]
					var vel := b[p[0] + 1]
					p[0] += 2
					if ch != 9:
						evs.append([tick, note, hi == 0x90 and vel > 0])
				elif hi == 0xC0 or hi == 0xD0:
					p[0] += 1
				else:
					p[0] += 2
		pos = end
	tempos.sort_custom(func(a, c): return a[0] < c[0])
	evs.sort_custom(func(a, c): return a[0] < c[0])
	var to_ms := func(tick: int) -> int:
		var ms := 0.0
		var last_t := 0
		var us := 500000
		for tp in tempos:
			if tp[0] > tick:
				break
			ms += (tp[0] - last_t) * us / 1000.0 / div
			last_t = tp[0]
			us = tp[1]
		ms += (tick - last_t) * us / 1000.0 / div
		return int(ms)
	var open := {}
	var out := PackedInt32Array()
	for e in evs:
		if e[2]:
			open[e[1]] = e[0]
		elif open.has(e[1]):
			var s: int = to_ms.call(open[e[1]])
			out.append_array([e[1], s, maxi(60, to_ms.call(e[0]) - s)])
			open.erase(e[1])
	# nach Startzeit sortieren und begrenzen
	var arr := []
	for i in out.size() / 3:
		arr.append([out[i * 3], out[i * 3 + 1], out[i * 3 + 2]])
	arr.sort_custom(func(a, c): return a[1] < c[1])
	var res := PackedInt32Array()
	var first: int = arr[0][1] if not arr.is_empty() else 0
	for i in mini(arr.size(), MAX_NOTES):
		res.append_array([arr[i][0], arr[i][1] - first, arr[i][2]])
	return res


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
	var b := FileAccess.get_file_as_bytes(path)
	return parse_midi(b)


## Datei ins Spielfenster gezogen: MIDI (Fritz spielt) oder MP3/OGG (Radio) in den Lieder-Ordner kopieren
func import_files(files: PackedStringArray) -> Array:
	var added := []
	for f in files:
		var lf := f.to_lower()
		var audio := lf.ends_with(".mp3") or lf.ends_with(".ogg")
		if not (audio or lf.ends_with(".mid") or lf.ends_with(".midi")):
			continue
		var b := FileAccess.get_file_as_bytes(f)
		if not audio and parse_midi(b).size() < 3:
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
		radio.bus = _radio_bus()
	radio_stop()
	var path := DIR + f.get_file()
	if not FileAccess.file_exists(path):
		return false
	var st: AudioStream = AudioStreamMP3.load_from_file(path) if f.to_lower().ends_with(".mp3") else AudioStreamOggVorbis.load_from_file(path)
	if st == null:
		return false
	radio.stream = st
	radio.volume_db = -40.0
	radio.create_tween().tween_property(radio, "volume_db", -2.0 + linear_to_db(maxf(0.01, float(main.cfg.vol) / 100.0)), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	radio.play(offset if offset > 0.0 and offset < st.get_length() - 1.0 else 0.0)  # Update 41: spaet dazugekommen = mitten im Lied
	radio_file = f.get_file()
	return true


## Update 45: eigener Bus mit Spektrum-Analyse, damit die Band die Schlaege im Radio hoert
func _radio_bus() -> String:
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
	if _warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -1
