## Überarbeitung C (Hacken-Gefühl und Klang): alle Klänge rund ums Hacken, im Code erzeugt.
## Ein Hieb besteht aus zwei Schichten: Schneide der Axt (hk_axt_<klasse>) + Holz des Baums (hk_holz_<art>_<variante>).
## Läuft im Hintergrund (hackgefuehl.gd), deshalb eigener Zufall und nur static.
extends RefCounted

## Holzart je Zone (0 Hain .. 28 Schneeberg): 0 Holz, 1 Bambus (hohl), 2 weich, 3 hart, 4 Kristall, 5 spröde,
## Update 158: 6 saftig (Banane, Farn), 7 Pilz, 8 Metall (Gold, Stein), 9 Klangholz (Kirsche, Teak), 10 Stern, 11 nass (Sumpf)
const HOLZ_VON := [1, 1, 0, 6, 2, 6, 9, 11, 0, 3, 11, 2, 3, 1, 9, 11, 5, 5, 4, 7, 2, 9, 8, 10, 4, 3, 7, 8, 0]
## Tonhöhe je Zone: zwei Zonen mit gleicher Holzart klingen trotzdem verschieden
const TON_VON := [1.12, 1.0, 1.0, 0.9, 0.92, 1.12, 0.88, 1.08, 1.14, 1.06, 0.94, 1.1, 0.86, 0.82, 1.0, 0.8, 0.9, 1.1, 1.0, 1.0, 1.24, 1.16, 1.12, 1.0, 1.16, 0.74, 0.8, 0.8, 1.2]
const VARIANTEN := 5
# [Moden [Hz, Abklingzeit s, Stärke] ..., Rauschen [Stärke, Abklingzeit, Tiefpass 0..1], Bums [Hz an, Hz aus, Abklingzeit, Stärke]]
# static var statt const, was Hintergrund-Aufgaben lesen: feste Listen sind in Godot 4.4 nicht fadensicher (falsche Werte, Absturz)
static var HOLZ := [
	[[[215.0, 0.038, 0.8], [432.0, 0.03, 0.85], [815.0, 0.018, 0.5]], [0.5, 0.006, 0.45], [120.0, 72.0, 0.045, 0.9]],
	[[[505.0, 0.055, 0.8], [1035.0, 0.03, 0.35], [1660.0, 0.014, 0.12]], [0.3, 0.004, 0.5], [170.0, 120.0, 0.03, 0.35]],
	[[[176.0, 0.04, 1.1], [330.0, 0.026, 0.7]], [0.6, 0.014, 0.22], [105.0, 62.0, 0.055, 0.9]],
	[[[168.0, 0.055, 0.8], [392.0, 0.05, 0.95], [905.0, 0.026, 0.5]], [0.45, 0.004, 0.55], [98.0, 52.0, 0.075, 1.0]],
	[[[262.0, 0.03, 0.6], [880.0, 0.11, 0.3], [1480.0, 0.08, 0.16], [2350.0, 0.04, 0.07]], [0.3, 0.003, 0.5], [130.0, 80.0, 0.035, 0.6]],
	[[[245.0, 0.034, 1.1], [608.0, 0.021, 0.9]], [0.8, 0.018, 0.4], [112.0, 66.0, 0.045, 0.8]],
	[[[148.0, 0.03, 0.9], [265.0, 0.016, 0.5]], [1.0, 0.03, 0.3], [128.0, 58.0, 0.05, 1.0]],
	[[[118.0, 0.07, 1.2], [236.0, 0.03, 0.35]], [0.2, 0.01, 0.12], [165.0, 70.0, 0.08, 1.2]],
	[[[340.0, 0.05, 0.6], [1120.0, 0.09, 0.28], [1790.0, 0.05, 0.14]], [0.55, 0.004, 0.55], [115.0, 60.0, 0.05, 0.9]],
	[[[294.0, 0.075, 1.0], [588.0, 0.05, 0.6], [1176.0, 0.025, 0.25]], [0.35, 0.004, 0.45], [125.0, 80.0, 0.04, 0.7]],
	[[[392.0, 0.05, 0.7], [1175.0, 0.14, 0.22], [1760.0, 0.12, 0.14]], [0.35, 0.004, 0.45], [120.0, 66.0, 0.05, 0.9]],
	[[[160.0, 0.035, 1.0], [372.0, 0.02, 0.6]], [1.1, 0.024, 0.18], [96.0, 50.0, 0.07, 1.0]],
]
## Axt-Klassen: 0 Holzaxt, 1 Stahl, 2 wuchtig, 3 Kristall, 4 Lava, 5 Donner, 6 Mond, 7 Ur-Klinge
static var AXT := [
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
			d["hk_holz_%d_%d" % [a, v]] = [_hieb(rng, rate, HOLZ[a], 1.0 + (v - 2) * 0.035), rate, false]
	for a in AXT.size():
		d["hk_axt_%d" % a] = [klopf(rng, rate, 0.34, AXT[a], 1.0, 0.42), rate, false]
	# Runde 214: "name~0", "name~1" ... sind verschiedene Aufnahmen von "name", hackton.gd macht daraus einen Zufalls-Klang
	for v in 3:
		d["hk_kern~%d" % v] = [_kern(rng, rate), rate, false]
	for v in 2:
		d["hk_krach_%d" % v] = [_krach(rng, rate, 0.6), rate, false]
		d["hk_aechz_%d" % v] = [_aechz(rng, rate, 0.95, 24.0 + 7.0 * v, 62.0 + 10.0 * v), rate, false]
	for v in 2:
		d["hk_sturz~%d" % v] = [_sturz(rng, rate), rate, false]
		d["hk_rumms_0~%d" % v] = [_rumms(rng, rate, 0.55, 118.0, 62.0, 0.09, 0.5), rate, false]
		d["hk_rumms_1~%d" % v] = [_rumms(rng, rate, 0.95, 92.0, 46.0, 0.16, 0.7), rate, false]
		d["hk_rumms_2~%d" % v] = [_rumms(rng, rate, 1.5, 74.0, 33.0, 0.3, 0.85), rate, false]
	for v in 4:  # Aufheben: rundes Holz, der Ton (C5) bleibt, damit die Leiter stimmt, nur der Anschlag ist jedes Mal anders
		d["hk_auf~%d" % v] = [klopf(rng, rate, 0.24, [[[523.3, 0.05, 0.7], [1046.5, 0.018, rng.randf_range(0.08, 0.3)], [262.0, 0.035, rng.randf_range(0.3, 0.6)], [rng.randf_range(1500.0, 2100.0), 0.006, 0.2]], [rng.randf_range(0.08, 0.2), 0.004, 0.3], [170.0, 110.0, 0.02, 0.3]], 1.0, 0.42), rate, false]
	d["hk_punkt"] = [klopf(rng, rate, 0.45, [[[523.3, 0.11, 0.7], [1569.0, 0.03, 0.12], [261.6, 0.09, 0.25]], [0.05, 0.002, 0.4], [180.0, 140.0, 0.01, 0.1]], 1.0, 0.34), rate, false]
	d.merge(fallen(rng, rate))
	# Update 158: Stimme vom sturen Baum: [Sekunden, [[Zeit 0..1, Hz, Laut o..a 0..1, Stärke]...]]
	d["st_hng"] = [_stimme(rng, rate, 0.75, [[0.0, 82, 0.2, 0.0], [0.08, 88, 0.25, 0.8], [0.7, 122, 0.45, 1.0], [0.85, 118, 0.5, 0.8], [1.0, 90, 0.2, 0.0]]), rate, false]
	d["st_hmpf"] = [_stimme(rng, rate, 0.42, [[0.0, 128, 0.1, 0.0], [0.1, 134, 0.12, 1.0], [0.55, 96, 0.05, 0.7], [1.0, 72, 0.0, 0.0]]), rate, false]
	d["st_ohh"] = [_stimme(rng, rate, 2.1, [[0.0, 120, 0.4, 0.0], [0.08, 168, 0.8, 0.9], [0.3, 176, 0.9, 1.0], [0.75, 104, 0.4, 0.8], [1.0, 62, 0.1, 0.0]]), rate, false]
	d["st_gaehn"] = [_stimme(rng, rate, 2.1, [[0.0, 84, 0.1, 0.0], [0.25, 148, 0.7, 0.7], [0.5, 172, 1.0, 1.0], [0.8, 108, 0.6, 0.7], [1.0, 70, 0.1, 0.0]]), rate, false]
	var hihi := []
	for k in 4:
		hihi += [[k * 0.25, 196 - 12 * k, 0.6, 0.0], [k * 0.25 + 0.05, 204 - 12 * k, 0.75, 1.0], [k * 0.25 + 0.15, 170 - 12 * k, 0.5, 0.35], [k * 0.25 + 0.2, 160 - 12 * k, 0.4, 0.0]]
	d["st_kicher"] = [_stimme(rng, rate, 0.75, hihi), rate, false]
	d["st_wusch"] = [_wusch(rng, rate), rate, false]
	d["st_patsch"] = [klopf(rng, rate, 0.25, [[[310.0, 0.03, 0.7], [705.0, 0.012, 0.5]], [1.1, 0.012, 0.5], [150.0, 80.0, 0.04, 0.8]], 1.0, 0.55), rate, false]
	# alte Namen, die auch andere benutzen (Helfer, Mühle, Duell ...): gleicher neuer Klang-Stil
	for v in 4:
		d["chop~%d" % v] = [_mix(d["hk_holz_0_%d" % v][0], d["hk_axt_%d" % (v % 2)][0], 0.6), rate, false]
		d["crit~%d" % v] = [_mix(d["hk_holz_3_%d" % v][0], d["hk_kern~%d" % (v % 3)][0], 0.66), rate, false]
	return d


## Update 223: so klingt der Aufschlag bei besonderem Holz (fallart.gd)
static func fallen(rng: RandomNumberGenerator, rate: int) -> Dictionary:
	var d := {}
	for v in 2:
		var s := PackedFloat32Array()   # Bambus: hohle Rohre klappern durcheinander und kommen zur Ruhe
		s.resize(int(rate * 0.9))
		var t := 0.0
		var pause := 0.035
		while t < 0.7:
			var st := rng.randf_range(0.5, 1.0) * exp(-t * 2.6)
			var hz := rng.randf_range(380.0, 760.0)
			_mode(s, rate, int(t * rate), hz, 0.045, st)
			_mode(s, rate, int(t * rate), hz * 2.07, 0.02, st * 0.5)
			_rausch(s, rng, rate, int(t * rate), 0.003, 0.5, st * 0.4)
			t += pause * rng.randf_range(0.5, 1.5)
			pause *= 1.13
		d["fa_bambus~%d" % v] = [_fertig(s, 0.6, 0.06), rate, false]
		s = PackedFloat32Array()        # Kristall: er zerspringt, die Scherben klimpern nach
		s.resize(int(rate * 1.3))
		_rausch(s, rng, rate, 0, 0.02, 0.7, 0.8)
		for k in 26:
			var ab := rng.randf() * rng.randf() * 0.9
			_mode(s, rate, int(ab * rate), rng.randf_range(1300.0, 4300.0), rng.randf_range(0.03, 0.16), rng.randf_range(0.15, 0.6) * (1.0 - ab))
		d["fa_glas~%d" % v] = [_fertig(s, 0.5, 0.1), rate, false]
		s = PackedFloat32Array()        # Gold: schwerer Gong, dann rollt und scheppert er
		s.resize(int(rate * 1.4))
		for m in [[196.0, 0.34, 0.9], [311.0, 0.3, 0.7], [523.0, 0.22, 0.5], [838.0, 0.15, 0.35], [1370.0, 0.08, 0.25]]:
			for s0 in [[0.0, 1.0], [0.24, 0.4], [0.43, 0.22], [0.56, 0.12]]:
				_mode(s, rate, int(s0[0] * rate), m[0] * rng.randf_range(0.98, 1.02), m[1], m[2] * s0[1])
		_bums(s, rate, 0, 110.0, 60.0, 0.08, 0.7)
		d["fa_blech~%d" % v] = [_fertig(s, 0.55, 0.15), rate, false]
		s = PackedFloat32Array()        # Matsch: dumpf hinein, es spritzt und schmatzt
		s.resize(int(rate * 0.8))
		_bums(s, rate, 0, 130.0, 48.0, 0.12, 1.0)
		_rausch(s, rng, rate, 0, 0.09, 0.1, 1.2)
		for k in 9:
			_tropfen(s, rate, int(rng.randf_range(0.08, 0.5) * rate), rng.randf_range(220.0, 520.0), rng.randf_range(0.1, 0.35))
		d["fa_matsch~%d" % v] = [_fertig(s, 0.6, 0.12), rate, false]
		s = PackedFloat32Array()        # sprödes Holz: bricht in viele Stücke
		s.resize(int(rate * 0.8))
		for k in 16:
			var ab := rng.randf() * rng.randf() * 0.55
			_rausch(s, rng, rate, int(ab * rate), rng.randf_range(0.004, 0.014), 0.45, rng.randf_range(0.3, 0.9))
			_mode(s, rate, int(ab * rate), rng.randf_range(420.0, 1300.0), 0.014, rng.randf_range(0.3, 0.8))
		_bums(s, rate, 0, 110.0, 52.0, 0.07, 0.7)
		d["fa_bruch~%d" % v] = [_fertig(s, 0.62, 0.08), rate, false]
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


## Runde 214: ein Axthieb. Vorher waren die fünf Varianten zu 98 % gleich und am Handylautsprecher bis zu 15 dB leiser.
## Jetzt trifft die Schneide jedes Mal eine andere Stelle (die Anteile klingen verschieden stark), ein Span bricht kurz danach, Splitter rieseln.
## Die Mitten (500 bis 1500 Hz) tragen den Klang auch auf kleinen Boxen, und alle Holzarten sind gleich laut.
static func _hieb(rng: RandomNumberGenerator, rate: int, b: Array, ton: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.34))
	for m: Array in b[0]:
		_mode(s, rate, 0, m[0] * ton * rng.randf_range(0.96, 1.04), m[1] * rng.randf_range(0.85, 1.25), m[2] * rng.randf_range(0.55, 1.3))
	var grund: float = b[0][0][0]
	_mode(s, rate, 0, clampf(grund * 2.92, 480.0, 1300.0) * ton * rng.randf_range(0.93, 1.07), 0.016, rng.randf_range(0.7, 1.15))
	_mode(s, rate, 0, clampf(grund * 5.2, 900.0, 2100.0) * ton * rng.randf_range(0.9, 1.1), 0.007, rng.randf_range(0.45, 0.8))
	_rausch(s, rng, rate, 0, b[1][1], b[1][2], b[1][0] * 1.9)
	var span := rng.randf_range(0.007, 0.026)  # der Span bricht
	_rausch(s, rng, rate, int(span * rate), 0.004, maxf(0.3, b[1][2]), b[1][0] * rng.randf_range(0.5, 1.1))
	_mode(s, rate, int(span * rate), grund * rng.randf_range(2.2, 3.4), 0.012, rng.randf_range(0.15, 0.45))
	for i in rng.randi_range(2, 6):  # Splitter
		var ab := int(rng.randf_range(0.04, 0.2) * rate)
		var st := rng.randf_range(0.04, 0.14)
		_rausch(s, rng, rate, ab, 0.0016, 0.5, st)
		_mode(s, rate, ab, rng.randf_range(900.0, 2600.0), 0.004, st)
	_bums(s, rate, 0, b[2][0] * ton, b[2][1] * ton, b[2][2], b[2][3] * 0.42)
	s = _fertig(s, 1.0, 0.03)
	for i in s.size():
		s[i] = tanh(s[i] * 1.6)  # macht aus dem tiefen Bums Obertöne: satt statt dumpf
	var q := 0.0
	var n := int(0.1 * rate)
	for i in n:
		q += s[i] * s[i]
	var f := minf(0.78, 0.135 / sqrt(q / n))
	for i in s.size():
		s[i] *= f
	return s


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


## Brummstimme aus Holz: Obertöne, die zwei Mundräume anheben. k = [Zeit 0..1, Hz, Mund zu..auf, Stärke], dazwischen gleitet es
static func _stimme(rng: RandomNumberGenerator, rate: int, sek: float, k: Array) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	var ph := 0.0
	var a := PackedFloat32Array()
	a.resize(16)
	var f := 100.0
	var st := 0.0
	var ziel := 0.0
	var j := 0
	for i in s.size():
		if i % 128 == 0:  # Mund und Tonhöhe reichen alle 6 ms
			var u := float(i) / s.size()
			while j < k.size() - 2 and u > k[j + 1][0]:
				j += 1
			var v := clampf((u - k[j][0]) / maxf(0.001, k[j + 1][0] - k[j][0]), 0.0, 1.0)
			f = lerpf(k[j][1], k[j + 1][1], v) * (1.0 + 0.02 * sin(i * 0.0016)) * rng.randf_range(0.99, 1.01)
			ziel = lerpf(k[j][3], k[j + 1][3], v)
			var auf := lerpf(k[j][2], k[j + 1][2], v)
			for h in 16:
				var hz := f * (h + 1)
				a[h] = (exp(-pow((hz - lerpf(300.0, 720.0, auf)) / 170.0, 2.0)) + 0.6 * exp(-pow((hz - lerpf(750.0, 1250.0, auf)) / 240.0, 2.0)) + 0.12) / sqrt(h + 1.0)
		st += (ziel - st) * 0.01
		ph += TAU * f / rate
		var y := 0.0
		for h in 16:
			y += sin(ph * (h + 1)) * a[h]
		s[i] = (y + rng.randf_range(-0.25, 0.25) * a[0]) * st
	return _fertig(s, 0.5, 0.05)


static func _wusch(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.4))
	var y := 0.0
	for i in s.size():
		var u := float(i) / s.size()
		y += (rng.randf_range(-1.0, 1.0) - y) * (0.08 + 0.3 * sin(u * PI))
		s[i] = y * sin(u * PI)
	return _fertig(s, 0.45, 0.05)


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
