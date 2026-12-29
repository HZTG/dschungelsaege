extends RefCounted
## Runde 215: rechnet aus einer eingesprochenen Aufnahme die Stimme eines Tiers (tierstimme.gd). Alles reine Rechnung, läuft im Neben-Faden.
## packen/entpacken: Mono, 11025 Hz, 4 Bit je Wert (IMA-ADPCM), etwa 5,5 kB je Sekunde.
## Tempo macht höher und schneller zugleich, dazu Wackeln (Huhn), Schnarren (Papagei, Krokodil), Zittern, Hall (Riese), Zischen (Schlange), Nase (Ameisenbär).

const RATE := 11025
const MAX_S := 4.0
const MAX_WERTE := int(RATE * MAX_S)
const MAX_BYTES := MAX_WERTE / 2 + 4
const KURVE_S := 0.05        # so fein ist die Mundbewegung
## tempo, wackel [Hz, wie stark, 1 = Gackern (steigt und reißt ab)], ring [Hz, Anteil], zitter [Hz, wie tief], hart, hall [s, Anteil], zisch, nase, dumpf; davor, danach: [Klang, dB, Höhe]
static var ART := {
	"affe": {"tempo": 1.5, "wackel": [8.0, 0.1, 0], "danach": ["kicher", -6.0, 1.2]},
	"kapi": {"tempo": 0.66, "dumpf": 0.45, "davor": ["kapi", -4.0, 0.9]},
	"huhn": {"tempo": 1.32, "wackel": [5.5, 0.45, 1], "zitter": [5.5, 0.75], "davor": ["huhn", -4.0, 1.2]},
	"papagei": {"tempo": 1.22, "hart": 5.0, "ring": [73.0, 0.55], "davor": ["bird", -4.0, 0.7]},
	"waschbaer": {"tempo": 1.18, "wackel": [3.0, 0.09, 0], "hart": 1.8, "danach": ["kicher", -8.0, 0.75]},
	"katze": {"tempo": 1.3, "wackel": [1.3, 0.2, 0], "danach": ["schnurr", -4.0, 1.1]},
	"eule": {"tempo": 0.84, "zitter": [5.0, 0.5], "hall": [0.16, 0.35], "davor": ["huhu", -6.0, 1.0]},
	"frosch": {"tempo": 0.92, "ring": [34.0, 0.8], "hart": 2.0, "davor": ["quak", -4.0, 1.0]},
	"kroete": {"tempo": 0.56, "dumpf": 0.3, "zitter": [2.2, 0.25]},
	"schlange": {"tempo": 1.05, "zisch": 0.5},
	"kroko": {"tempo": 0.62, "hart": 3.5, "ring": [27.0, 0.45]},
	"ameisenbaer": {"tempo": 0.95, "nase": 0.85},
	"riese": {"tempo": 0.44, "hall": [0.24, 0.5], "dumpf": 0.35},
	"schwein": {"tempo": 0.85, "ring": [21.0, 0.6], "davor": ["tapir", -10.0, 0.9]},
	"vogel": {"tempo": 1.65, "wackel": [11.0, 0.08, 0], "davor": ["kueken", -6.0, 1.0]},
}
static var SCHRITT := PackedInt32Array([7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767])
static var RUCK := PackedInt32Array([-1, -1, -1, -1, 2, 4, 6, 8])


## Ein Wert weiter: [neuer Wert, neue Stufe]
static func _weiter(code: int, wert: int, stufe: int) -> Array:
	var s := SCHRITT[stufe]
	var d := (s >> 3) + (s if code & 4 else 0) + ((s >> 1) if code & 2 else 0) + ((s >> 2) if code & 1 else 0)
	return [clampi(wert - d if code & 8 else wert + d, -32768, 32767), clampi(stufe + RUCK[code & 7], 0, 88)]


static func packen(w: PackedFloat32Array) -> PackedByteArray:
	var n := mini(w.size(), MAX_WERTE) & ~1
	var out := PackedByteArray()
	out.resize(n / 2)
	var wert := 0
	var stufe := 0
	for i in n:
		var d := clampi(int(w[i] * 32767.0), -32768, 32767) - wert
		var code := 0
		if d < 0:
			code = 8
			d = -d
		var s := SCHRITT[stufe]
		for b in [4, 2, 1]:
			if d >= s:
				code |= b
				d -= s
			s >>= 1
		var z := _weiter(code, wert, stufe)
		wert = z[0]
		stufe = z[1]
		out[i >> 1] = out[i >> 1] | (code << (4 * (i & 1)))
	return out


static func entpacken(b: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(b.size() * 2)
	var wert := 0
	var stufe := 0
	for i in out.size():
		var z := _weiter((b[i >> 1] >> (4 * (i & 1))) & 15, wert, stufe)
		wert = z[0]
		stufe = z[1]
		out[i] = wert / 32768.0
	return out


## Stille vorn und hinten weg, auf gute Lautstärke bringen. Leer = da war nichts zu hören
static func putzen(w: PackedFloat32Array) -> PackedFloat32Array:
	var laut := 0.0
	for x in w:
		laut = maxf(laut, absf(x))
	if laut < 0.012 or w.size() < RATE / 5:
		return PackedFloat32Array()
	var von := 0
	var bis := w.size() - 1
	while absf(w[von]) < laut * 0.12:
		von += 1
	while absf(w[bis]) < laut * 0.08:
		bis -= 1
	var out := w.slice(maxi(0, von - RATE / 25), mini(w.size(), bis + RATE / 8))
	var mal := minf(12.0, 0.85 / laut)
	for i in out.size():
		out[i] *= mal * minf(1.0, minf(i, out.size() - i) / 150.0)   # ohne Knacks an den Enden
	return out


## {st: AudioStreamWAV, kurve: Mund 0..1 alle KURVE_S, s: Länge}
static func stimme(b: PackedByteArray, art: String) -> Dictionary:
	var a: Dictionary = ART.get(art, ART.affe)
	var roh := entpacken(b)
	var tempo: float = a.tempo
	var wa: Array = a.get("wackel", [0.0, 0.0, 0])
	var ring: Array = a.get("ring", [0.0, 0.0])
	var zi: Array = a.get("zitter", [0.0, 0.0])
	var hall: Array = a.get("hall", [0.0, 0.0])
	var hart: float = a.get("hart", 0.0)
	var zisch: float = a.get("zisch", 0.0)
	var nase: float = a.get("nase", 0.0)
	var dumpf: float = a.get("dumpf", 0.0)
	var w := PackedFloat32Array()
	var kurve := PackedFloat32Array()
	var ort := 0.0
	var n := 0
	var huelle := 0.0
	var tp := 0.0
	var tp2 := 0.0
	var n1 := 0.0
	var n2 := 0.0
	var je := int(RATE * KURVE_S)
	var spitze := 0.0
	var nachhall := int(float(hall[0]) * RATE)
	var rest := nachhall * 3
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 215
	while ort < roh.size() - 1 or rest > 0:
		var t := float(n) / RATE
		var x := 0.0
		if ort < roh.size() - 1:
			var i := int(ort)
			x = lerpf(roh[i], roh[i + 1], ort - i)
			var ph := t * float(wa[0])
			ort += tempo * (1.0 + float(wa[1]) * (fposmod(ph, 1.0) * 2.0 - 1.0 if wa[2] else sin(TAU * ph)))
		else:
			rest -= 1
		huelle = maxf(absf(x), huelle * 0.997)
		if zisch > 0.0:  # scharfes S über der Stimme
			var r := zufall.randf_range(-1.0, 1.0)
			x = x * 0.75 + (r - tp2) * huelle * zisch
			tp2 = r
		if nase > 0.0:  # schmaler Ton um 950 Hz, wie mit zugehaltener Nase
			var y := x * 0.22 + 1.52 * n1 - 0.86 * n2
			n2 = n1
			n1 = y
			x = lerpf(x, y, nase)
		if ring[1]:
			x *= 1.0 - float(ring[1]) + float(ring[1]) * sin(TAU * float(ring[0]) * t) * 1.5
		if hart > 0.0:
			x = tanh(x * hart) * 0.75
		if zi[1]:
			x *= 1.0 - float(zi[1]) * (0.5 + 0.5 * cos(TAU * float(zi[0]) * t))
		if dumpf > 0.0:
			tp += (x - tp) * (1.0 - dumpf)
			x = tp
		if nachhall and n >= nachhall:
			x += w[n - nachhall] * float(hall[1])
		w.append(x)
		spitze = maxf(spitze, absf(x))
		if n % je == 0:
			kurve.append(0.0)
		kurve[-1] = maxf(kurve[-1], absf(x))
		n += 1
	var mal := 0.9 / maxf(spitze, 0.05)
	var pcm := PackedByteArray()
	pcm.resize(w.size() * 2)
	for i in w.size():
		pcm.encode_s16(i * 2, int(clampf(w[i] * mal, -1.0, 1.0) * 32767.0))
	for i in kurve.size():
		kurve[i] = clampf(kurve[i] * mal * 1.25, 0.0, 1.0)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.data = pcm
	return {"st": st, "kurve": kurve, "s": float(w.size()) / RATE}


static func selbsttest() -> Array:
	var f := []
	var w := PackedFloat32Array()
	for i in RATE * 2:  # eine halbe Sekunde Stille, eine Sekunde Ton, wieder Stille
		w.append(0.3 * sin(TAU * 220.0 * i / RATE) if i > RATE / 2 and i < RATE * 3 / 2 else 0.0)
	var p := putzen(w)
	if p.size() < RATE * 0.98 or p.size() > RATE * 1.25:
		f.append("tierfilter putzen %d" % p.size())
	var b := packen(p)
	var z := entpacken(b)
	var fehler := 0.0
	for i in z.size():
		fehler += absf(z[i] - p[i])
	if b.size() > RATE * 0.63 or fehler / z.size() > 0.03:
		f.append("tierfilter packt schlecht: %d Bytes, Fehler %.3f" % [b.size(), fehler / z.size()])
	if not putzen(PackedFloat32Array([0.0, 0.001])).is_empty():
		f.append("tierfilter hört Stille")
	var lang := {}
	for a in ART:
		var s := stimme(b, a)
		lang[a] = s.s
		if s.st.data.size() < 4000 or s.kurve.size() < 5 or Array(s.kurve).max() < 0.5:
			f.append("tierfilter %s leer" % a)
	if not (lang.affe < 0.8 and lang.kapi > 1.45 and lang.riese > lang.kapi):
		f.append("tierfilter Tempo %s" % lang)
	return f
