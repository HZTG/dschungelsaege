## Überarbeitung C (Hacken-Gefühl und Klang): alle Klänge rund ums Hacken, im Code erzeugt.
## Ein Hieb besteht aus zwei Schichten: Schneide der Axt (hk_axt_<klasse>) + Holz des Baums (hk_holz_<art>_<variante>).
## Läuft im Hintergrund (hackgefuehl.gd), deshalb eigener Zufall und nur static.
extends RefCounted

## Holzart je Zone (0 Hain .. 28 Schneeberg): 0 Holz, 1 Bambus (hohl), 2 weich, 3 hart, 4 Kristall, 5 spröde
const HOLZ_VON := [1, 1, 0, 2, 2, 2, 0, 0, 0, 3, 3, 2, 3, 1, 0, 3, 5, 5, 4, 2, 0, 0, 3, 3, 4, 3, 2, 3, 0]
const VARIANTEN := 3
# [Moden [Hz, Abklingzeit s, Stärke] ..., Rauschen [Stärke, Abklingzeit, Tiefpass 0..1], Bums [Hz an, Hz aus, Abklingzeit, Stärke]]
const HOLZ := [
	[[[215.0, 0.038, 0.8], [432.0, 0.03, 0.85], [815.0, 0.018, 0.5]], [0.5, 0.006, 0.45], [120.0, 72.0, 0.045, 0.9]],
	[[[505.0, 0.055, 0.8], [1035.0, 0.03, 0.35], [1660.0, 0.014, 0.12]], [0.3, 0.004, 0.5], [170.0, 120.0, 0.03, 0.35]],
	[[[176.0, 0.04, 1.1], [330.0, 0.026, 0.7]], [0.6, 0.014, 0.22], [105.0, 62.0, 0.055, 0.9]],
	[[[168.0, 0.055, 0.8], [392.0, 0.05, 0.95], [905.0, 0.026, 0.5]], [0.45, 0.004, 0.55], [98.0, 52.0, 0.075, 1.0]],
	[[[262.0, 0.03, 0.6], [880.0, 0.11, 0.3], [1480.0, 0.08, 0.16], [2350.0, 0.04, 0.07]], [0.3, 0.003, 0.5], [130.0, 80.0, 0.035, 0.6]],
	[[[245.0, 0.034, 1.1], [608.0, 0.021, 0.9]], [0.8, 0.018, 0.4], [112.0, 66.0, 0.045, 0.8]],
]
## Axt-Klassen: 0 Holzaxt, 1 Stahl, 2 wuchtig, 3 Kristall, 4 Lava, 5 Donner, 6 Mond, 7 Ur-Klinge
const AXT := [
	[[[690.0, 0.022, 0.8]], [0.55, 0.005, 0.35], [140.0, 95.0, 0.02, 0.3]],
	[[[2050.0, 0.03, 0.13], [3240.0, 0.018, 0.05], [940.0, 0.012, 0.35]], [0.6, 0.004, 0.6], [150.0, 90.0, 0.02, 0.3]],
	[[[1230.0, 0.04, 0.35], [610.0, 0.045, 0.8]], [0.6, 0.007, 0.45], [92.0, 46.0, 0.07, 0.9]],
	[[[1760.0, 0.12, 0.16], [2637.0, 0.09, 0.08], [880.0, 0.02, 0.3]], [0.4, 0.003, 0.55], [150.0, 90.0, 0.02, 0.25]],
	[[[520.0, 0.045, 0.8], [1040.0, 0.02, 0.3]], [0.5, 0.055, 0.3], [84.0, 44.0, 0.08, 0.8]],
	[[[415.0, 0.06, 0.8], [830.0, 0.03, 0.45]], [0.7, 0.03, 0.4], [70.0, 36.0, 0.13, 1.0]],
	[[[1318.5, 0.15, 0.2], [1975.5, 0.11, 0.09], [660.0, 0.03, 0.25]], [0.35, 0.02, 0.35], [130.0, 80.0, 0.025, 0.3]],
	[[[1046.5, 0.07, 0.2], [523.3, 0.09, 0.35]], [0.3, 0.012, 0.35], [180.0, 60.0, 0.06, 0.7]],
]


## Name -> [Samples, Rate, Schleife]
static func alle(rate: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var d := {}
	for a in HOLZ.size():
		for v in VARIANTEN:
			d["hk_holz_%d_%d" % [a, v]] = [klopf(rng, rate, 0.3, HOLZ[a], 1.0 + (v - 1) * 0.035, 0.62), rate, false]
	for a in AXT.size():
		d["hk_axt_%d" % a] = [klopf(rng, rate, 0.34, AXT[a], 1.0, 0.42), rate, false]
	d["hk_kern"] = [_kern(rng, rate), rate, false]
	for v in 2:
		d["hk_krach_%d" % v] = [_krach(rng, rate, 0.6), rate, false]
		d["hk_aechz_%d" % v] = [_aechz(rng, rate, 0.95, 24.0 + 7.0 * v, 62.0 + 10.0 * v), rate, false]
	d["hk_sturz"] = [_sturz(rng, rate), rate, false]
	d["hk_rumms_0"] = [_rumms(rng, rate, 0.55, 118.0, 62.0, 0.09, 0.5), rate, false]
	d["hk_rumms_1"] = [_rumms(rng, rate, 0.95, 92.0, 46.0, 0.16, 0.7), rate, false]
	d["hk_rumms_2"] = [_rumms(rng, rate, 1.5, 74.0, 33.0, 0.3, 0.85), rate, false]
	d["hk_auf"] = [klopf(rng, rate, 0.2, [[[523.3, 0.035, 0.6], [1046.5, 0.015, 0.15], [262.0, 0.03, 0.5]], [0.12, 0.003, 0.4], [160.0, 110.0, 0.02, 0.3]], 1.0, 0.36), rate, false]
	d["hk_punkt"] = [klopf(rng, rate, 0.45, [[[523.3, 0.11, 0.7], [1569.0, 0.03, 0.12], [261.6, 0.09, 0.25]], [0.05, 0.002, 0.4], [180.0, 140.0, 0.01, 0.1]], 1.0, 0.34), rate, false]
	d["hk_saege"] = [_saege(rng, rate), rate, true]
	# alte Namen, die auch andere benutzen (Helfer, Mühle, Duell ...): gleicher neuer Klang-Stil
	d["chop"] = [_mix(d["hk_holz_0_1"][0], d["hk_axt_1"][0], 0.6), rate, false]
	d["crit"] = [_mix(d["hk_holz_3_1"][0], d["hk_kern"][0], 0.66), rate, false]
	d["creak"] = d["hk_aechz_0"]
	return d


## Grundgeräusche einer Umgebung, nahtlose Schleifen (11 kHz reicht, es ist nur weiches Rauschen)
static func bett(art: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(art)
	var rate := 11025
	var sek := 6.0
	var n := int(rate * sek)
	var s := PackedFloat32Array()
	match art:
		"blaetter":
			s = _luft(rng, rate, n, 0.30, 0.045, 3, 2)
		"wind":
			s = _luft(rng, rate, n, 0.10, 0.008, 2, 1)
		"wasser":
			s = _luft(rng, rate, n, 0.16, 0.03, 2, 5)
			for k in 26:  # Gluckern
				_tropfen(s, rate, rng.randi_range(0, n - 1), rng.randf_range(280.0, 620.0), rng.randf_range(0.05, 0.16))
		"glut":
			s = _luft(rng, rate, n, 0.035, 0.004, 1, 3)
			for k in 34:  # Knistern
				var i0 := rng.randi_range(0, n - 1)
				var st := rng.randf_range(0.05, 0.22)
				for i in 40:
					s[(i0 + i) % n] += rng.randf_range(-1.0, 1.0) * st * exp(-i / 9.0)
		"nacht":
			s = _luft(rng, rate, n, 0.08, 0.01, 1, 2)
			for i in n:
				s[i] *= 0.35
			for st: Array in [[2890.0, 0.5, 0.0, 0.07], [3260.0, 0.75, 0.21, 0.05], [2450.0, 1.0, 0.47, 0.045]]:  # drei Grillen
				var p0 := rng.randf() * TAU
				for i in n:
					var u := fposmod(float(i) / rate - st[2], st[1])
					if u < 0.18:
						var puls := sin(PI * fmod(u, 0.06) / 0.06)
						s[i] += sin(p0 + TAU * st[0] * i / rate) * puls * puls * st[3] * sin(PI * u / 0.18)
	return [_fertig(s, 0.5, 0.0), rate, true]


# ---------------------------------------------------------------- Bausteine

## Holz-Schlag: Moden (schwingendes Holz) + kurzer Anschlag + tiefer Bums
static func klopf(rng: RandomNumberGenerator, rate: int, sek: float, b: Array, ton: float, spitze: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	for m: Array in b[0]:
		_mode(s, rate, 0, m[0] * ton * rng.randf_range(0.985, 1.015), m[1], m[2])
	_rausch(s, rng, rate, 0, b[1][1], b[1][2], b[1][0] * 1.9)  # der Anschlag macht das Knackige
	_bums(s, rate, 0, b[2][0] * ton, b[2][1] * ton, b[2][2], b[2][3] * 0.42)  # Tiefen nur als Körper: auf kleinen Boxen hört man sie nicht
	return _fertig(s, spitze, 0.02)


## abklingender Sinus als Rekursion (schnell)
static func _mode(s: PackedFloat32Array, rate: int, ab: int, f: float, tau: float, amp: float) -> void:
	var om := TAU * f / rate
	var r := exp(-1.0 / (tau * rate))
	var a1 := 2.0 * r * cos(om)
	var a2 := r * r
	var y2 := 0.0
	var y1 := amp * r * sin(om)
	for i in range(ab, mini(s.size(), ab + int(tau * 8.0 * rate))):
		s[i] += y2
		var y := a1 * y1 - a2 * y2
		y2 = y1
		y1 = y


static func _rausch(s: PackedFloat32Array, rng: RandomNumberGenerator, rate: int, ab: int, tau: float, glatt: float, amp: float) -> void:
	var k := exp(-1.0 / (tau * rate))
	var e := amp / sqrt(glatt)
	var y := 0.0
	for i in range(ab, mini(s.size(), ab + int(tau * 7.0 * rate))):
		y += (rng.randf_range(-1.0, 1.0) - y) * glatt
		s[i] += y * e
		e *= k


static func _bums(s: PackedFloat32Array, rate: int, ab: int, f0: float, f1: float, tau: float, amp: float) -> void:
	var k := exp(-1.0 / (tau * rate))
	var kf := exp(-1.0 / (tau * 0.6 * rate))
	var e := amp
	var df := f0 - f1
	var ph := 0.0
	var an := 0.0
	for i in range(ab, mini(s.size(), ab + int(tau * 7.0 * rate))):
		ph += TAU * (f1 + df) / rate
		an = minf(1.0, an + 0.02)  # 2 ms Anstieg, kein Klick
		s[i] += sin(ph) * e * an
		e *= k
		df *= kf


## feste Spitze, weiches Ende: alles gleich laut, nichts übersteuert, kein Knacks
static func _fertig(s: PackedFloat32Array, spitze: float, aus: float) -> PackedFloat32Array:
	var mitte := 0.0
	for v in s:
		mitte += v
	mitte /= maxf(1.0, s.size())
	var p := 0.001
	for v in s:
		p = maxf(p, absf(v - mitte))
	var f := spitze / p
	var na := int(aus * 22050.0)
	for i in s.size():
		s[i] = (s[i] - mitte) * f * (minf(1.0, float(s.size() - i) / na) * minf(1.0, i / 12.0) if na > 0 else 1.0)
	return s


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array, spitze: float) -> PackedFloat32Array:
	var s := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var kurz := b if a.size() >= b.size() else a
	for i in kurz.size():
		s[i] += kurz[i]
	return _fertig(s, spitze, 0.02)


# ---------------------------------------------------------------- Zusammengesetzt

## Kombo-Punkt: das Holz spaltet sich (zwei schnelle Knacker, dann satter Körper)
static func _kern(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.42))
	for st: Array in [[0.0, 0.7], [0.017, 1.0], [0.041, 0.45]]:
		var ab := int(st[0] * rate)
		_rausch(s, rng, rate, ab, 0.007, 0.42, 1.1 * st[1])
		_mode(s, rate, ab, 310.0 * rng.randf_range(0.95, 1.05), 0.04, 0.8 * st[1])
		_mode(s, rate, ab, 690.0 * rng.randf_range(0.95, 1.05), 0.022, 0.55 * st[1])
	_bums(s, rate, 0, 105.0, 55.0, 0.07, 0.34)
	return _fertig(s, 0.6, 0.03)


## Fasern reißen: Knacker, die immer dichter kommen
static func _krach(rng: RandomNumberGenerator, rate: int, sek: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	var t := 0.0
	var pause := 0.075
	while t < sek - 0.12:
		var ab := int(t * rate)
		var st := rng.randf_range(0.35, 1.0)
		_rausch(s, rng, rate, ab, rng.randf_range(0.003, 0.009), 0.4, 0.5 * st)
		_mode(s, rate, ab, rng.randf_range(260.0, 420.0), 0.02, 0.6 * st)
		_mode(s, rate, ab, rng.randf_range(600.0, 1050.0), 0.009, 0.4 * st)
		t += pause * rng.randf_range(0.5, 1.4)
		pause *= 0.93
	_bums(s, rate, 0, 120.0, 60.0, 0.05, 0.7)
	return _fertig(s, 0.62, 0.08)


## Ächzen: Ruckgleiten (Impulse, die schneller werden) regt den Stamm an, wie eine echte alte Tür
static func _aechz(rng: RandomNumberGenerator, rate: int, sek: float, f0: float, f1: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	var t := 0.0
	while t < sek - 0.03:
		var u := t / sek
		var st := sin(PI * pow(u, 0.7)) * rng.randf_range(0.6, 1.0)
		var ab := int(t * rate)
		_mode(s, rate, ab, 190.0 + 40.0 * u, 0.02, 0.7 * st)
		_mode(s, rate, ab, 345.0 + 90.0 * u, 0.014, 0.6 * st)
		_mode(s, rate, ab, 720.0 + 160.0 * u, 0.006, 0.25 * st)
		t += rng.randf_range(0.8, 1.2) / lerpf(f0, f1, u)
	return _fertig(s, 0.42, 0.1)


## Krone rauscht durch die Luft, wird bis zum Aufprall lauter
static func _sturz(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 1.1))
	var y := 0.0
	var z := 0.0
	for i in s.size():
		var u := float(i) / s.size()
		var g := 0.04 + 0.22 * u * u
		y += (rng.randf_range(-1.0, 1.0) - y) * g
		z += (y - z) * 0.01  # Tiefes raus: Rauschen statt Grollen
		s[i] = (y - z) / sqrt(g) * u * u * (0.75 + 0.25 * sin(u * 70.0))
	return _fertig(s, 0.4, 0.12)


## Aufprall: tiefer Schlag, Erde, dann Äste und Laub
static func _rumms(rng: RandomNumberGenerator, rate: int, sek: float, f0: float, f1: float, tau: float, spitze: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	_bums(s, rate, 0, f0, f1, tau, 0.7)
	_mode(s, rate, 0, f0 * 1.9, tau * 0.6, 0.55)
	_mode(s, rate, 0, f0 * 3.1, tau * 0.35, 0.35)
	_rausch(s, rng, rate, 0, tau * 0.5, 0.14, 1.0)
	_rausch(s, rng, rate, int(0.03 * rate), sek * 0.2, 0.35, 0.22)
	for k in int(6 + sek * 9.0):  # brechende Äste
		var ab := int(rng.randf_range(0.015, sek * 0.45) * rate)
		var st := rng.randf_range(0.12, 0.45) * (1.0 - float(ab) / s.size())
		_mode(s, rate, ab, rng.randf_range(300.0, 900.0), 0.012, st)
		_rausch(s, rng, rate, ab, 0.004, 0.45, st * 0.6)
	return _fertig(s, spitze, 0.15)


## Motor + Kette, nahtlose Schleife (1 s, ganze Schwingungen)
static func _saege(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var s := _luft(rng, rate, rate, 0.3, 0.05, 1, 0)
	for i in s.size():
		var t := float(i) / rate
		var v := 0.0
		for h in [[1.0, 0.55], [2.0, 0.45], [3.0, 0.22], [4.0, 0.16], [6.0, 0.08]]:
			v += sin(TAU * 74.0 * h[0] * t + h[0] * h[0]) * h[1]
		s[i] = v * (0.8 + 0.2 * sin(TAU * 37.0 * t)) + s[i] * 0.35 * (0.6 + 0.4 * sin(TAU * 148.0 * t))
	return _fertig(s, 0.42, 0.0)


## Weiches Rauschen als nahtlose Schleife; glatt = Tiefpass, tief = was unten weggenommen wird, wellen = Schwellen pro Schleife
static func _luft(rng: RandomNumberGenerator, rate: int, n: int, glatt: float, tief: float, w1: int, w2: int) -> PackedFloat32Array:
	var ueber := int(rate * 0.25)
	var roh := PackedFloat32Array()
	roh.resize(n + ueber)
	var y := 0.0
	var z := 0.0
	for i in roh.size():
		y += (rng.randf_range(-1.0, 1.0) - y) * glatt
		z += (y - z) * tief
		roh[i] = y - z
	var s := PackedFloat32Array()
	s.resize(n)
	var p := rng.randf() * TAU
	for i in n:
		var v := roh[i]
		if i < ueber:  # Ende in den Anfang blenden
			var u := float(i) / ueber
			v = roh[i] * sqrt(u) + roh[n + i] * sqrt(1.0 - u)
		var a := TAU * i / n
		s[i] = v * (0.66 + 0.22 * sin(a * w1 + p) + 0.12 * sin(a * w2 + p * 2.0))
	var laut := 0.001
	for v in s:
		laut = maxf(laut, absf(v))
	for i in n:
		s[i] /= laut
	return s


static func _tropfen(s: PackedFloat32Array, rate: int, ab: int, f: float, amp: float) -> void:
	var ph := 0.0
	for i in int(rate * 0.09):
		var t := float(i) / rate
		ph += TAU * f * (1.0 + t * 7.0) / rate
		s[(ab + i) % s.size()] += sin(ph) * exp(-t * 40.0) * minf(1.0, t * 300.0) * amp


# ---------------------------------------------------------------- Messen (--klangmessen=ORDNER): Pegel und Übersteuern prüfen

static func messen(ordner: String) -> int:
	var t0 := Time.get_ticks_msec()
	var d := alle(22050)
	print("KLANG erzeugt in %d ms" % (Time.get_ticks_msec() - t0))
	for a in ["blaetter", "wind", "wasser", "glut", "nacht"]:
		d["bett_" + a] = bett(a)
	var schlecht := 0
	for k: String in d:
		var s: PackedFloat32Array = d[k][0]
		var p := 0.0
		var q := 0.0
		var sprung := 0.0
		for i in s.size():
			p = maxf(p, absf(s[i]))
			q += s[i] * s[i]
			if i > 0:
				sprung = maxf(sprung, absf(s[i] - s[i - 1]))
		var naht := absf(s[0] - s[s.size() - 1])  # Schleifen: kein Knacks am Übergang; Einzelklänge: endet leise
		var ok := p < 0.9 and p > 0.1 and naht < maxf(0.12, sprung)
		schlecht += 0 if ok else 1
		print("KLANG %-14s %.2f s  spitze %.2f  rms %.1f dB%s" % [k, float(s.size()) / d[k][1], p, linear_to_db(sqrt(q / s.size())), "" if ok else "  SCHLECHT"])
		if ordner != "":
			var w := AudioStreamWAV.new()
			w.format = AudioStreamWAV.FORMAT_16_BITS
			w.mix_rate = d[k][1]
			var b := PackedByteArray()
			b.resize(s.size() * 2)
			for i in s.size():
				b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 30000.0))
			w.data = b
			w.save_to_wav(ordner.path_join(k + ".wav"))
	return schlecht
