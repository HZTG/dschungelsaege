## Update 58 (Adrian: "die sounds wenn nen besonderer baum spawnt ... zu laut passt nicht ... schoenere sounds die
## gluecksgefuehle erzeugen"): warme Glockenspiel-/Marimba-Toene mit weichem Anschlag und kleinem Hall statt
## harter Sinus-Pieps. build() laeuft am Ende von main._build_sfx und ersetzt/ergaenzt Eintraege in main.sfx.
extends RefCounted

const ECHO := [[0.11, 0.22], [0.23, 0.1]]  # [Verzoegerung s, Lautstaerke]: kleiner Raum, klingt nach


static func build(main: Node, rate: int) -> void:
	# Muenze: zwei helle, aber runde Toene (C6, E6)
	main.sfx["coin"] = main._wav(chime(rate, [1046.5, 1318.5], 0.065, 0.45, 0.42), rate)
	# Kaufen / Freischalten: Dur-Dreiklang hoch (C5 E5 G5 C6)
	main.sfx["buy"] = main._wav(chime(rate, [523.3, 659.3, 784.0, 1046.5], 0.075, 0.7, 0.4), rate)
	main.sfx["ping"] = main._wav(chime(rate, [784.0, 1174.7], 0.08, 0.5, 0.36), rate)
	main.sfx["perfekt"] = main._wav(chime(rate, [1046.5, 1568.0], 0.05, 0.4, 0.34), rate)
	# Gewinn in der Halle: Dreiklang hoch und Schlussakkord
	main.sfx["klingel"] = main._wav(win(rate), rate)
	# Besonderer Baum erscheint: leises Harfen-Glitzern (pentatonisch), statt Alarm
	main.sfx["funkeln"] = main._wav(chime(rate, [523.3, 587.3, 659.3, 784.0, 880.0, 1046.5, 1174.7, 1318.5], 0.045, 1.1, 0.22), rate)
	# Ereignis beginnt: weiche Fanfare (G4 C5 E5 G5)
	main.sfx["fanfare"] = main._wav(chime(rate, [392.0, 523.3, 659.3, 784.0], 0.12, 0.9, 0.32), rate)
	# Fisch beisst: Wasser-Plopp mit kleinem Gloeckchen
	main.sfx["biss"] = main._wav(plopp(rate), rate)
	# Warnung (Saege heiss): zwei tiefe Holztoene statt Sirene
	main.sfx["warnung"] = main._wav(chime(rate, [392.0, 311.1], 0.14, 0.35, 0.3), rate)
	# Update 62 Tiere: Frosch-Quak, Eulen-Huhu, Herzchen beim Streicheln
	main.sfx["quak"] = main._wav(quak(rate), rate)
	main.sfx["huhu"] = main._wav(huhu(rate), rate)
	main.sfx["herz"] = main._wav(chime(rate, [659.3, 784.0, 1318.5], 0.06, 0.5, 0.3), rate)


## Ein Ton: Grundton + leise Oktave darunter (Waerme) + Obertoene, die schneller verklingen (wie Holz/Metall-Stab).
static func _note(t: float, f: float) -> float:
	var att := minf(1.0, t * 300.0)  # 3 ms Anschlag, kein Klick
	var v := sin(TAU * f * t) * exp(-t * 5.0)
	v += 0.22 * sin(TAU * f * 0.5 * t) * exp(-t * 4.0)
	v += 0.28 * sin(TAU * f * 2.0 * t) * exp(-t * 10.0)
	v += 0.1 * sin(TAU * f * 3.01 * t) * exp(-t * 16.0)
	return v * att


static func chime(rate: int, freqs: Array, step: float, tail: float, vol: float) -> PackedFloat32Array:
	var n := int(rate * (step * freqs.size() + tail))
	var s := PackedFloat32Array()
	s.resize(n)
	for k in freqs.size():
		var start := int(k * step * rate)
		var f: float = freqs[k]
		for i in range(start, n):
			s[i] += _note(float(i - start) / rate, f)
	return _finish(s, rate, vol)


static func win(rate: int) -> PackedFloat32Array:
	var s := chime(rate, [523.3, 659.3, 784.0], 0.08, 0.0, 1.0)
	var n := int(rate * 1.4)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in mini(s.size(), n):
		out[i] = s[i]
	var start := int(0.26 * rate)
	for i in range(start, n):
		var t := float(i - start) / rate
		for f in [523.3, 659.3, 784.0, 1046.5]:
			out[i] += _note(t, f) * 0.6
	return _finish(out, rate, 0.4)


static func plopp(rate: int) -> PackedFloat32Array:
	var n := int(rate * 0.6)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		ph += TAU * (650.0 - 420.0 * minf(1.0, t / 0.07)) / rate
		s[i] = sin(ph) * exp(-t * 28.0) * minf(1.0, t * 500.0)
		if t > 0.06:
			s[i] += _note(t - 0.06, 1568.0) * 0.4
	return _finish(s, rate, 0.4)


## Zwei kurze, knarzige Quaks (Grundton springt hoch, Rechteck-artig weich)
static func quak(rate: int) -> PackedFloat32Array:
	var n := int(rate * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var k := 0.0 if t < 0.22 else 0.24
		var tt := t - k
		if tt > 0.16:
			continue
		ph += TAU * (180.0 + 260.0 * tt / 0.16) / rate
		var env := minf(1.0, tt * 200.0) * (1.0 - tt / 0.16)
		s[i] = (tanh(4.0 * sin(ph)) * 0.6 + 0.4 * sin(ph * 3.0)) * env
	return _finish(s, rate, 0.32)


## Eule: zwei weiche, hohle Huu-Toene
static func huhu(rate: int) -> PackedFloat32Array:
	var n := int(rate * 1.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / rate
		for st in [[0.0, 0.32, 392.0], [0.45, 0.6, 370.0]]:
			var tt: float = t - st[0]
			if tt >= 0.0 and tt < st[1]:
				var env: float = sin(PI * tt / st[1])
				s[i] += (sin(TAU * st[2] * tt) + 0.15 * sin(TAU * st[2] * 2.0 * tt)) * env * env
	return _finish(s, rate, 0.3)


## Kleiner Hall, dann auf feste Spitze bringen: alle neuen Klaenge gleich laut, nie uebersteuert.
static func _finish(s: PackedFloat32Array, rate: int, vol: float) -> PackedFloat32Array:
	var out := s.duplicate()
	for e in ECHO:
		var d := int(e[0] * rate)
		for i in range(d, s.size()):
			out[i] += s[i - d] * e[1]
	var peak := 0.001
	for v in out:
		peak = maxf(peak, absf(v))
	var fade := int(0.05 * rate)
	for i in out.size():
		out[i] *= vol / peak * minf(1.0, float(out.size() - i) / fade)
	return out
