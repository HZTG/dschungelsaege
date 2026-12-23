extends RefCounted
## Update 149: Aus einer MIDI-Datei wird ein Satz für die Band. Jeder Musiker bekommt seine eigene Stimme.
## lesen():  Datei -> Dreiergruppen [Wort, Beginn ms, Dauer ms]. Das Wort packt Note, Schlagzeug, Stimme, GM-Instrument und Anschlag.
##           Dazu eine Gruppe pro Schlag [META | Eins | Dreier, ms, Länge], damit Takt und Tempowechsel mitreisen.
## satz():   Dreiergruppen -> wer spielt wann was. Rollen nach Instrument, Tonhöhe und Dichte; was der Datei fehlt
##           (Schlagzeug, Bass, Akkorde), wird aus Takt und Akkorden genau dieses Liedes ergänzt.
## Fremde Dateien: überall Grenzen, keine Schleife ohne Ende.

const META := 1 << 30
const MAX_NOTES := 6000
const MAX_SCHLAEGE := 3000
const MAX_MS := 900000
const MAX_DATEI := 2000000
const MAX_EREIGNISSE := 60000

## static var statt const: feste Listen sind in Godot 4.4 nicht fadensicher (Absturz, wenn zwei Fäden sie gleichzeitig lesen)
static var WER := ["fritz", "bongo", "ronny", "tiki", "quaki", "rosi", "fine"]
enum {FRITZ, BONGO, RONNY, TIKI, QUAKI, ROSI, FINE}
## Tonbereich je Musiker: tiefster, höchster, Mitte. Stimmen rücken als Ganzes um Oktaven dorthin
static var LAGE := {FRITZ: [40, 79, 57], RONNY: [28, 52, 38], TIKI: [62, 93, 77], ROSI: [57, 81, 68], FINE: [55, 91, 72]}
const FELD := 5            # ev: ms, wer, Note, Dauer, Anschlag + Merker
const LEAD := 256          # Melodie: fällt nie aus, Fritz übernimmt sie, wenn der Musiker Pause macht
const ECHT := 512          # steht so in der Datei
const AUF := 1024          # Fritz: Aufschlag
## Bongos Trommeln und Quakis Schlagwerk (Note im Ereignis)
enum {CONGA, TIEF, MITTE, HOCH, SLAP, BLOCK}
enum {RASSEL, RASSEL_LANG, BECKEN}


static func wort(note: int, stimme := 0, prog := 0, vel := 96, trommel := false) -> int:
	return note | (128 if trommel else 0) | stimme << 8 | prog << 13 | vel << 20


# ---------------------------------------------------------------- Datei lesen

static func _be(b: PackedByteArray, at: int, n: int) -> int:
	var v := 0
	for i in n:
		v = (v << 8) | b[at + i]
	return v


static func _vlq(b: PackedByteArray, pos: Array, end: int) -> int:
	var v := 0
	for i in 4:
		if pos[0] >= end:
			break
		var c := b[pos[0]]
		pos[0] += 1
		v = (v << 7) | (c & 0x7f)
		if c & 0x80 == 0:
			break
	return v


static func _kennung(b: PackedByteArray, at: int, k: String) -> bool:
	return b.slice(at, at + 4) == k.to_ascii_buffer()


## Standard-MIDI-Datei (Format 0/1). Kaputt oder leer = leeres Feld, abgeschnitten = so weit, wie es geht
static func lesen(b: PackedByteArray) -> PackedInt32Array:
	var leer := PackedInt32Array()
	if b.size() < 14 or b.size() > MAX_DATEI or not _kennung(b, 0, "MThd"):
		return leer
	var div := _be(b, 12, 2)
	if div == 0 or div & 0x8000:
		return leer  # SMPTE-Zeit: selten, nicht unterstützt
	# Ein Ereignis = eine Zahl, damit Godot schnell sortiert: Tick, Art (0 aus, 1 Einstellung, 2 an), Spur, Kanal, Note, Anschlag
	var evs := PackedInt64Array()
	var tempi := {0: 500000}
	var takte := {}
	var ende := 0
	var pos := 8 + _be(b, 4, 4)
	var spur := 0
	while pos + 8 <= b.size() and spur < 64 and evs.size() < MAX_EREIGNISSE:
		var end := mini(pos + 8 + _be(b, pos + 4, 4), b.size())
		if _kennung(b, pos, "MTrk"):
			var sp := _spur(b, pos + 8, end, spur, tempi, takte, MAX_EREIGNISSE - evs.size())
			ende = maxi(ende, sp[0])
			evs.append_array(sp[1])
			spur += 1
		pos = end
	evs.sort()
	var uhr := _uhr(tempi, div)
	var roh := _noten(evs, uhr, ende)
	if roh.is_empty():
		return leer
	var erst: int = roh[0][1]
	var out := PackedInt32Array()
	for r in roh:
		if r[1] - erst < MAX_MS:
			out.append_array([r[0], r[1] - erst, r[2]])
	if takte.is_empty():
		takte = _takt_raten(roh, div)
	_schlaege(out, uhr, takte, div, roh, erst)
	return out


## Eine Spur -> [letzter Tick, Ereignisse]
static func _spur(b: PackedByteArray, start: int, end: int, spur: int, tempi: Dictionary, takte: Dictionary, platz: int) -> Array:
	var evs := PackedInt64Array()
	var p := [start]
	var tick := 0
	var status := 0
	while p[0] < end and evs.size() < platz:
		tick = mini(tick + _vlq(b, p, end), 1 << 30)
		if p[0] >= end:
			break
		if b[p[0]] & 0x80:
			status = b[p[0]]
			p[0] += 1
		if status < 0x80:
			break  # Datensalat: Rest der Spur weglassen
		if status >= 0xF0:  # Meta oder SysEx
			var typ := -1
			if status == 0xFF:
				if p[0] >= end:
					break
				typ = b[p[0]]
				p[0] += 1
			var ln := _vlq(b, p, end)
			if p[0] + ln > end or typ == 0x2F:
				break
			if typ == 0x51 and ln == 3 and tempi.size() < 4000:
				tempi[tick] = clampi(_be(b, p[0], 3), 100000, 4000000)
			elif typ == 0x58 and ln >= 2 and b[p[0]] > 0 and b[p[0]] <= 32 and b[p[0] + 1] <= 5 and takte.size() < 1000:
				takte[tick] = [b[p[0]], 1 << b[p[0] + 1]]
			p[0] += ln
			status = 0
			continue
		var hi := status & 0xF0
		var kopf := (tick << 26) | (spur << 18) | ((status & 15) << 14)
		if hi == 0xC0 or hi == 0xD0:
			if hi == 0xC0 and p[0] < end:
				evs.append(kopf | (1 << 24) | ((b[p[0]] & 127) << 7))
			p[0] += 1
			continue
		if p[0] + 2 > end:
			break
		var d1 := b[p[0]] & 127
		var d2 := b[p[0] + 1] & 127
		p[0] += 2
		if hi == 0x90 and d2 > 0:
			evs.append(kopf | (2 << 24) | (d1 << 7) | d2)
		elif hi == 0x80 or hi == 0x90:
			evs.append(kopf | (d1 << 7))
		elif hi == 0xB0 and d1 == 7:  # Lautstärke des Kanals
			evs.append(kopf | (1 << 24) | (d2 << 7) | 1)
	return [tick, evs]


## [[Tick...], [ms bis dahin...], [Mikrosekunden pro Viertel...], Ticks pro Viertel]
static func _uhr(tempi: Dictionary, div: int) -> Array:
	var tk := PackedInt64Array(tempi.keys())
	tk.sort()
	var ms := PackedFloat64Array([0.0])
	for i in range(1, tk.size()):
		ms.append(ms[i - 1] + float(tk[i] - tk[i - 1]) * tempi[tk[i - 1]] / 1000.0 / div)
	var us := PackedInt32Array()
	for t in tk:
		us.append(tempi[t])
	return [tk, ms, us, div]


static func _ms(uhr: Array, tick: int) -> int:
	var i: int = maxi(0, (uhr[0] as PackedInt64Array).bsearch(tick, false) - 1)
	return int(minf(uhr[1][i] + float(tick - uhr[0][i]) * uhr[2][i] / 1000.0 / uhr[3], 2.0e9))


## Ereignisse -> [[Wort, ms, Dauer, Tick, Tick-Dauer], ...] nach Beginn sortiert, höchstens MAX_NOTES
static func _noten(evs: PackedInt64Array, uhr: Array, ende: int) -> Array:
	var prog := PackedInt32Array()
	prog.resize(16)
	var laut := PackedInt32Array()
	laut.resize(16)
	laut.fill(100)
	var offen := {}  # Spur+Kanal+Note -> [[Tick, Wort], ...] (gleiche Note kann überlappen)
	var stimmen := {}
	var out := []
	for e in evs:
		var tick := e >> 26
		var art := (e >> 24) & 3
		var ch := (e >> 14) & 15
		var note := (e >> 7) & 127
		var vel := e & 127
		if art == 1:
			if vel == 1:
				laut[ch] = note
			else:
				prog[ch] = note
			continue
		var key := (e >> 7) & 0x1FFFF
		if art == 2:
			if out.size() >= MAX_NOTES * 2 or laut[ch] == 0:
				continue
			vel = clampi(vel * laut[ch] / 100, 8, 127)
			var sk := (((e >> 14) & 0x3FF) << 7) | prog[ch]
			if not stimmen.has(sk):
				stimmen[sk] = mini(stimmen.size(), 31)
			if not offen.has(key):
				offen[key] = []
			offen[key].append([tick, wort(note, stimmen[sk], prog[ch], vel, ch == 9)])
		elif offen.has(key) and not offen[key].is_empty():
			_note_dazu(out, uhr, offen[key].pop_front(), tick)
	for k in offen:  # nie losgelassen: klingt höchstens zwei Schläge
		for o in offen[k]:
			_note_dazu(out, uhr, o, mini(maxi(ende, o[0]), o[0] + 2 * uhr[3]))
	out.sort_custom(func(a, c): return a[1] < c[1] if a[1] != c[1] else a[0] < c[0])
	return out.slice(0, MAX_NOTES)


static func _note_dazu(out: Array, uhr: Array, o: Array, bis: int) -> void:
	var s := _ms(uhr, o[0])
	out.append([o[1], s, clampi(_ms(uhr, bis) - s, 60, 20000), o[0], bis - o[0]])


## Schläge und Einsen der ganzen Datei anhängen
static func _schlaege(out: PackedInt32Array, uhr: Array, takte: Dictionary, div: int, roh: Array, erst: int) -> void:
	var letzter: int = roh[-1][3] + mini(roh[-1][4], div * 4)
	var tk := takte.keys()
	tk.sort()
	var ms := func(t: int) -> int: return _ms(uhr, t) if t >= 0 else int(t * uhr[2][0] / 1000.0 / div)
	var i := -1
	var takt := [4, 4]
	var tick: int = mini(0, tk[0])
	var n := 0
	var runden := 0
	while tick <= letzter and n < MAX_SCHLAEGE and runden < 40000:
		while i + 1 < tk.size() and tk[i + 1] <= tick:
			i += 1
			takt = takte[tk[i]]
		var dreier: bool = takt[1] == 8 and takt[0] % 3 == 0  # 3/8, 6/8, 9/8, 12/8: ein Schlag = drei Achtel
		var schlag: int = maxi(1, div * 3 / 2 if dreier else div)
		var rest: int = maxi(1, div * 4 * int(takt[0]) / int(takt[1]))
		var eins := true
		while rest > 0 and n < MAX_SCHLAEGE:
			var lang := mini(schlag, rest)
			var a: int = ms.call(tick)
			var z: int = ms.call(tick + lang)
			if z > erst - 3000 and z > a and a - erst < MAX_MS:
				out.append_array([META | int(eins) | (2 if dreier else 0), a - erst, z - a])
				n += 1
			eins = false
			tick += lang
			rest -= lang
			runden += 1


## Kein Takt in der Datei: 4/4 oder 3/4 und wo die Eins liegt. Lange Töne stehen gern auf der Eins, selten über den Taktstrich
static func _takt_raten(roh: Array, div: int) -> Dictionary:
	var best := -1.0e9
	var out := {0: [4, 4]}
	var n := mini(roh.size(), 400)
	for q in [4, 3]:
		var takt: int = q * div
		for h in q * 2:
			var off: int = roh[0][3] + h * div / 2 - (takt if h > 0 else 0)
			var sc := 0.0
			var sum := 0.001
			for i in n:
				if roh[i][0] & 128:
					continue
				var lang := minf(float(roh[i][4]) / div, 3.0)
				var p: int = posmod(roh[i][3] - off, takt)
				sum += lang
				if p < div / 16:
					sc += lang * lang * 0.93 + 0.47
				elif p + roh[i][4] > takt + div / 3:
					sc -= lang
				if q == 4 and absi(p - 2 * div) < div / 16:
					sc += lang * 0.54
			sc = sc / sum * q + (0.1 if q == 4 else 0.0) + (2.05 if h == 0 else (0.27 if h == 2 else 0.0))
			if sc > best:
				best = sc
				out = {off: [q, 4]}
	return out


# ---------------------------------------------------------------- fürs Netz: Zeiten als Abstände, dann gepackt

static func packen(data: PackedInt32Array) -> PackedByteArray:
	var d := PackedInt32Array(data)
	var alt := 0
	for i in range(1, d.size(), 3):
		var t := d[i]
		d[i] = t - alt
		alt = t
	return d.to_byte_array().compress(FileAccess.COMPRESSION_DEFLATE)


## Leer, wenn etwas nicht stimmt (kommt von Mitspielern)
static func auspacken(z: PackedByteArray) -> PackedInt32Array:
	if z.is_empty() or z.size() > 120000:
		return PackedInt32Array()
	var b := z.decompress_dynamic((MAX_NOTES + MAX_SCHLAEGE) * 12, FileAccess.COMPRESSION_DEFLATE)
	if b.size() % 12 != 0:
		return PackedInt32Array()
	var d := b.to_int32_array()
	var alt := 0
	for i in range(1, d.size(), 3):
		alt += d[i]
		d[i] = alt
	return d


# ---------------------------------------------------------------- Satz für die Band

## {"ev": [ms, wer, Note, Dauer, Anschlag|Merker]*, "schlag": [ms, Länge, Eins, Dreier]*, "akk": [Grundton, Terz, Quinte] je Schlag,
##  "mel": [ms, Note]*, "ende": ms, "aktiv": {wer: [von, bis]*}}
static func satz(data: PackedInt32Array) -> Dictionary:
	var noten := []   # [ms, Note, Dauer, Anschlag, Stimme, Programm]
	var trommel := []
	var sch := PackedInt32Array()
	for i in data.size() / 3:
		if data[i * 3] & META:
			_schlag_dazu(sch, data[i * 3], data[i * 3 + 1], data[i * 3 + 2])
	for i in data.size() / 3:
		if data[i * 3] & META == 0 and noten.size() + trommel.size() < MAX_NOTES:
			_note_lesen(noten, trommel, data[i * 3], data[i * 3 + 1], data[i * 3 + 2])
	noten.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	trommel.sort_custom(func(a, b): return a[0] < b[0])
	var ende := 0
	for n in noten + trommel:
		ende = maxi(ende, n[0] + n[2])
	if sch.is_empty():
		sch = _notschlaege(noten, ende)
	var lied := {"ev": PackedInt32Array(), "schlag": sch, "mel": PackedInt32Array(), "ende": ende, "aktiv": {}, "akk": PackedInt32Array()}
	var stimmen := {}
	for n in noten:
		stimmen[n[4]] = true
	lied.akk = _akkorde(noten, sch, stimmen.size() == 1 and _mehrklang(noten) < 0.2)
	var teile := {}   # wer -> [[ms, Note, Dauer, Merker], ...]
	for w in WER.size():
		teile[w] = []
	if not noten.is_empty() or not trommel.is_empty():
		_verteilen(noten, teile, sch)
		_schlagzeug(trommel, teile)
		_begleitung(teile, noten + trommel, sch, lied.akk, ende)
	_fertig(teile, lied)
	return lied


static func _schlag_dazu(sch: PackedInt32Array, w: int, t: int, d: int) -> void:
	if sch.size() < MAX_SCHLAEGE * 4 and t < MAX_MS and t > -20000 and (sch.is_empty() or t >= sch[-4] + 40):
		sch.append_array([t, clampi(d, 60, 12000), w & 1, (w >> 1) & 1])


static func _note_lesen(noten: Array, trommel: Array, w: int, t: int, d: int) -> void:
	if t < 0 or t > MAX_MS:
		return
	var vel := (w >> 20) & 127
	(trommel if w & 128 else noten).append([t, w & 127, clampi(d, 40, 20000), vel if vel > 0 else 96, (w >> 8) & 31, (w >> 13) & 127])


## Daten ohne Takt: vier Schläge, Länge = der typische Abstand der Töne
static func _notschlaege(noten: Array, ende: int) -> PackedInt32Array:
	var ab := []
	for i in range(1, noten.size()):
		if noten[i][0] - noten[i - 1][0] > 60:
			ab.append(noten[i][0] - noten[i - 1][0])
	ab.sort()
	var d: int = ab[ab.size() / 2] if not ab.is_empty() else 500
	while d < 300:
		d *= 2
	while d > 800:
		d /= 2
	var sch := PackedInt32Array()
	for k in mini(ende / d + 1, MAX_SCHLAEGE):
		sch.append_array([k * d, d, int(k % 4 == 0), 0])
	return sch


## Anteil der Töne, die zusammen mit anderen erklingen (0 = reine Melodie)
static func _mehrklang(nt: Array) -> float:
	var n := 0
	for i in range(1, nt.size()):
		var a: Array = nt[i - 1]
		var b: Array = nt[i]
		if b[0] - a[0] < 30 or a[0] + a[2] - b[0] > mini(a[2], b[2]) / 2 + 40:
			n += 1
	return float(n) / maxi(1, nt.size())


## Schlag-Nummer zu einer Zeit (0, wenn davor)
static func schlag_nr(sch: PackedInt32Array, ms: int) -> int:
	var a := 0
	var b := sch.size() / 4 - 1
	while a < b:
		var m := (a + b + 1) / 2
		if sch[m * 4] <= ms:
			a = m
		else:
			b = m - 1
	return a


## Instrumenten-Familie aus dem GM-Programm
static func _familie(p: int) -> String:
	if (p >= 32 and p < 40) or p in [43, 58, 87]:
		return "bass"
	if (p >= 52 and p < 55) or p == 85:
		return "stimme"
	if p in [47, 55, 113, 115, 116, 117, 118] or p >= 119:
		return "geraeusch"
	if p < 8 or (p >= 16 and p < 22) or p == 23:
		return "tasten"
	if p < 16 or p in [45, 46, 98, 108, 112, 114]:
		return "platten"
	if (p >= 24 and p < 32) or (p >= 104 and p < 108):
		return "gitarre"
	if (p >= 48 and p < 52) or (p >= 88 and p < 104):
		return "flaeche"
	return "melodie"  # Flöten, Rohrblatt, Blech, Geige, Mundharmonika, Synth-Leads


static var WERT := {"stimme": 4.0, "melodie": 3.5, "tasten": 2.0, "gitarre": 1.5, "platten": 1.5, "flaeche": 1.0}


## Jede Stimme der Datei bekommt ihren Musiker
static func _verteilen(noten: Array, teile: Dictionary, sch: PackedInt32Array) -> void:
	var st := {}
	for n in noten:
		if not st.has(n[4]):
			st[n[4]] = []
		st[n[4]].append(n)
	var solo := []     # einstimmig
	var voll := []     # Akkorde
	var bass := []
	for k in st:
		var v := _stimme(st[k], sch)
		if v.fam == "bass":
			bass.append(v)
		elif v.fam != "geraeusch":
			(solo if _mehrklang(st[k]) < 0.25 else voll).append(v)
	solo.sort_custom(func(a, b): return a.wert > b.wert)
	if bass.is_empty() and solo.size() + voll.size() > 1:  # tiefste einzelne Linie ist der Bass
		for v in solo:
			if v.h < 50.0 and v.fam != "stimme" and (bass.is_empty() or v.h < bass[0].h):
				bass = [v]
		solo.erase(bass[0] if not bass.is_empty() else null)
	for v in bass:
		_geben(teile, RONNY, v.n, ECHT)
	if not voll.is_empty() and (solo.is_empty() or (solo[0].dicht < 0.15 and solo[0].n.size() < 12)):  # nur Akkorde: oberste Linie = Melodie
		var oben: Dictionary = voll.reduce(func(a, b): return a if a.h * minf(1.0, a.dicht * 3.0) > b.h * minf(1.0, b.dicht * 3.0) else b)
		var linien := _teilen(oben.n, bass.is_empty() and voll.size() == 1)
		voll.erase(oben)
		solo.push_front({"n": linien[0], "fam": "melodie", "h": 72.0, "dicht": 1.0})
		_geben(teile, RONNY, linien[2], ECHT)
		if not linien[1].is_empty():
			voll.push_front({"n": linien[1], "fam": oben.fam, "h": 60.0, "dicht": oben.dicht})
	if teile[RONNY].is_empty():  # Bass aus den tiefsten Tönen der Akkord-Stimmen
		for v in voll:
			var l := _teilen(v.n, true)
			_geben(teile, RONNY, l[2], ECHT)
			v.n = l[0] + l[1]
	_oberstimmen(solo, voll, teile, sch)


static func _stimme(nt: Array, sch: PackedInt32Array) -> Dictionary:
	var hoehe := 0.0
	var vel := 0.0
	for n in nt:
		hoehe += n[1]
		vel += n[3]
	hoehe /= nt.size()
	var fam := _familie(nt[0][5])
	var dicht := _belegt(nt, sch).size() / maxf(1.0, sch.size() / 4.0)
	var wert: float = WERT.get(fam, 0.0) + 3.0 * dicht + clampf((hoehe - 55.0) / 12.0, -2.0, 2.0) + vel / nt.size() / 127.0
	return {"n": nt, "fam": fam, "h": hoehe, "dicht": dicht, "wert": wert}


## Melodien auf Tiki, Rosi und Fine, Akkorde auf Fritz und Fine. Wer schon spielt, bekommt nichts obendrauf
static func _oberstimmen(solo: Array, voll: Array, teile: Dictionary, sch: PackedInt32Array) -> void:
	var belegt := {FRITZ: {}, TIKI: {}, ROSI: {}, FINE: {}}
	for i in solo.size():
		var v: Dictionary = solo[i]
		var wahl := [TIKI, ROSI, FINE]
		if v.fam == "stimme":
			wahl = [ROSI, TIKI, FINE]
		elif i > 0 and v.fam in ["platten", "tasten"]:
			wahl = [FINE, TIKI, ROSI]
		elif i > 0 and v.fam == "gitarre":
			wahl = []
		var bv := _belegt(v.n, sch)
		var ziel := FRITZ
		for w in wahl:
			if _ueberlappt(bv, belegt[w]) < 0.2:
				ziel = w
				break
		var allein: bool = i == 0 or (ziel in [TIKI, ROSI] and _ueberlappt(bv, _belegt(solo[0].n, sch)) < 0.2)  # löst die Melodie ab
		belegt[ziel].merge(bv)
		_geben(teile, ziel, v.n, ECHT | (LEAD if allein else 0))
	voll.sort_custom(func(a, b): return a.fam == "gitarre" and b.fam != "gitarre")
	for v in voll:
		var bv := _belegt(v.n, sch)
		var ziel := FINE if v.fam == "platten" or _ueberlappt(bv, belegt[FRITZ]) > _ueberlappt(bv, belegt[FINE]) + 0.3 else FRITZ
		belegt[ziel].merge(bv)
		_geben(teile, ziel, v.n, ECHT)
	if solo.is_empty() or solo[0].fam == "stimme":
		return
	for p in [[TIKI, ROSI], [ROSI, TIKI]]:  # nur eine Melodie: Tiki und Rosi wechseln sich alle vier Takte ab
		if not teile[p[0]].is_empty() and teile[p[1]].is_empty():
			var takt := _takt_nr(sch)
			var alt: Array = teile[p[0]]
			teile[p[0]] = []
			for k in 2:
				var stueck := alt.filter(func(n): return takt[schlag_nr(sch, n[0] + 40)] / 4 % 2 == k)
				if k == 0:
					teile[p[0]] = stueck
				else:
					for n in _lage(p[1], stueck):
						teile[p[1]].append(n)
			break


static func _geben(teile: Dictionary, wer: int, nt: Array, merker: int) -> void:
	for n in _lage(wer, nt):
		n[3] |= merker
		teile[wer].append(n)


## Ganze Stimme um Oktaven in den Bereich des Musikers, einzelne Ausreißer extra: immer der richtige Ton, nur höher oder tiefer
static func _lage(wer: int, nt: Array) -> Array:
	var sum := 0.0
	for n in nt:
		sum += n[1]
	var l: Array = LAGE[wer]
	var um := 12 * roundi((l[2] - sum / maxi(1, nt.size())) / 12.0)
	return nt.map(func(n): return [n[0], in_lage(n[1] + um, l[0], l[1]), n[2], n[3]])


static func in_lage(n: int, von: int, bis: int) -> int:
	while n < von:
		n += 12
	while n > bis:
		n -= 12
	return n


static func _belegt(nt: Array, sch: PackedInt32Array) -> Dictionary:
	var out := {}
	for n in nt:
		for b in range(schlag_nr(sch, n[0] + 30), schlag_nr(sch, n[0] + n[2] - 30) + 1):
			out[b] = true
	return out


static func _ueberlappt(a: Dictionary, b: Dictionary) -> float:
	var n := 0
	for k in a:
		n += int(b.has(k))
	return float(n) / maxi(1, a.size())


static func _takt_nr(sch: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var t := -1
	for i in sch.size() / 4:
		t += sch[i * 4 + 2]
		out.append(maxi(t, 0))
	return out


## Akkord-Stimme -> [oberste Linie, Mitte, tiefste Linie]. Oben = nichts Höheres klingt gerade, unten = nichts Tieferes
static func _teilen(nt: Array, mit_bass: bool) -> Array:
	var oben := []
	var rest := []
	var unten := []
	var schnitt := -1.0
	for i in nt.size():
		var n: Array = nt[i]
		var hoch := true
		var tief: bool = mit_bass and n[1] < 55
		for j in range(maxi(0, i - 24), mini(nt.size(), i + 12)):
			var m: Array = nt[j]
			if j != i and m[0] < n[0] + 25 and m[0] + m[2] > n[0] + 60:
				hoch = hoch and (m[1] < n[1] or (m[1] == n[1] and j > i))
				tief = tief and (m[1] > n[1] or (m[1] == n[1] and j > i))
		if hoch and not tief and (schnitt < 0.0 or n[1] > schnitt - 11.0):
			schnitt = n[1] if schnitt < 0.0 else lerpf(schnitt, n[1], 0.12)
			oben.append(n)
		elif tief:
			unten.append(n)
		else:
			rest.append(n)
	return [oben, rest, unten]


# ---------------------------------------------------------------- Schlagzeug der Datei (GM-Kanal 10)

static func _schlagzeug(trommel: Array, teile: Dictionary) -> void:
	var letzte := {}
	for n in trommel:
		var z := _trommel(n[1])
		var key: int = z[0] * 10 + z[1]
		if n[0] - int(letzte.get(key, -999)) < 45:
			continue
		letzte[key] = n[0]
		teile[z[0]].append([n[0], z[1], n[2], n[3] | ECHT])


static func _trommel(n: int) -> Array:
	match n:
		35, 36, 64, 66:
			return [BONGO, CONGA]
		41, 43, 61, 63:
			return [BONGO, TIEF]
		45, 47, 62, 65:
			return [BONGO, MITTE]
		48, 50, 60:
			return [BONGO, HOCH]
		37, 56, 75, 76, 77:
			return [BONGO, BLOCK]
		38, 39, 40:
			return [BONGO, SLAP]
		49, 52, 55, 57:
			return [QUAKI, BECKEN]
		46, 51, 53, 54, 58, 59, 74, 81:
			return [QUAKI, RASSEL_LANG]
	return [QUAKI, RASSEL]  # Hi-Hat, Maracas, Cabasa und alles Unbekannte


# ---------------------------------------------------------------- Akkorde

static var DUR := [0, 2, 4, 5, 7, 9, 11]
## Einstimmige Lieder: Stufen der Tonart [Grundton, Terz, Vorliebe, Ton, der im Takt vorkommen muss (oder -1)]
static var STUFEN := [[0, 4, 0.15, -1], [2, 3, 0.0, -1], [4, 3, 0.0, -1], [5, 4, 0.15, -1], [7, 4, 0.15, -1], [9, 3, 0.05, -1], [4, 4, 0.2, 8], [2, 4, 0.0, 6]]


## Dur-Tonart mit den meisten passenden Tönen (Moll landet auf der Paralleltonart, das passt)
static func _tonart(noten: Array) -> int:
	var best := 0
	var best_sc := -1.0
	for k in 12:
		var sc := 0.0
		for n in noten:
			if posmod(n[1] - k, 12) in DUR:
				sc += n[2] * (1.05 if posmod(n[1] - k, 12) in [0, 4, 7] else 1.0)
		sc *= 1.0 + 0.0001 * (12 - k)
		if posmod(noten[-1][1] - k, 12) in [0, 9]:
			sc *= 1.01  # Schlusston = Grundton
		if sc > best_sc:
			best_sc = sc
			best = k
	return best


## Je Schlag [Grundton 0..11, Terz 3/4, Quinte 6/7]. Ein Akkord pro Takt, bei vollen Sätzen auch pro halbem Takt
static func _akkorde(noten: Array, sch: PackedInt32Array, einzeln: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	var nb := sch.size() / 4
	if noten.is_empty():
		for i in nb:
			out.append_array([0, 4, 7])
		return out
	var key := _tonart(noten)
	var gesamt := PackedFloat32Array()
	gesamt.resize(12)
	for n in noten:
		gesamt[n[1] % 12] += n[2]
	var cands := []
	if einzeln:
		for s in STUFEN:
			cands.append([(key + s[0]) % 12, s[1], s[2], -1 if s[3] < 0 else (key + s[3]) % 12])
	else:
		for r in 12:
			cands.append([r, 4, 0.0, -1])
			cands.append([r, 3, 0.0, -1])
	var lage := {"n": noten, "sch": sch, "cands": cands, "ges": gesamt, "einzeln": einzeln, "j0": 0}
	var alt: Array = [key, 4, 7, 0.0]
	var b := 0
	while b < nb:
		var bis := b + 1
		while bis < nb and sch[bis * 4 + 2] == 0 and (einzeln or bis - b != 2):
			bis += 1
		var ganz := _strecke(lage, b, bis, alt)
		var folge := [ganz]
		if einzeln and bis - b == 4:  # Akkordwechsel in der Taktmitte nur, wenn er deutlich besser passt
			var h1 := _strecke(lage, b, b + 2, alt)
			var h2 := _strecke(lage, b + 2, bis, h1)
			if h1[3] + h2[3] > ganz[3] + 0.3 * absf(ganz[3]) + 100.0:
				folge = [h1, h2]
		for i in bis - b:
			alt = folge[i * folge.size() / (bis - b)]
			out.append_array([alt[0], alt[1], alt[2]])
		b = bis
	return out


## Bester Akkord für die Schläge b bis bis (ohne bis): [Grundton, Terz, Quinte, Güte]
static func _strecke(l: Dictionary, b: int, bis: int, alt: Array) -> Array:
	var noten: Array = l.n
	var sch: PackedInt32Array = l.sch
	var t0 := sch[b * 4]
	var t1 := sch[(bis - 1) * 4] + sch[(bis - 1) * 4 + 1]
	while l.j0 < noten.size() and noten[l.j0][0] < t0 - 20000:
		l.j0 += 1
	var w := PackedFloat32Array()
	w.resize(12)
	var sum := 0.0
	var tief := 999
	for j in range(l.j0, noten.size()):
		var n: Array = noten[j]
		if n[0] >= t1 - 40:
			break
		var ov := mini(n[0] + n[2], t1) - maxi(n[0], t0)
		if ov > 40:
			w[n[1] % 12] += ov * (1.6 if n[0] < t0 + 80 else 1.0)
			sum += ov
			if n[0] < t0 + sch[b * 4 + 1] / 2 and n[1] < tief:
				tief = n[1]
	if sum <= 0.0:
		return [alt[0], alt[1], alt[2], 0.0]
	var rand: bool = l.einzeln and (b == 0 or t1 >= noten[-1][0])
	return _bester(l.cands, w, sum, l.ges, -1 if l.einzeln or tief >= 60 else tief % 12, alt, noten[-1][1] % 12 if rand else -1)


## tief: Tonname des Basstons, schluss: Tonname des Schlusstons (Anfang und Ende stehen gern auf dem Grundakkord), -1 = egal
static func _bester(cands: Array, w: PackedFloat32Array, sum: float, gesamt: PackedFloat32Array, tief: int, alt: Array, schluss: int) -> Array:
	var best: Array = alt
	var best_sc := -1.0e9
	var g_max := 1.0
	for x in gesamt:
		g_max = maxf(g_max, x)
	for c in cands:
		if c[3] >= 0 and w[c[3]] <= 0.0:
			continue
		var r: int = c[0]
		var te: int = (r + c[1]) % 12
		var q := 6 if w[(r + 7) % 12] <= 0.0 and w[(r + 6) % 12] > sum * 0.15 else 7
		var qu := (r + q) % 12
		var sc: float = w[r] * 1.1 + w[te] + w[qu] * 0.9 + c[2] * sum
		for pc in 12:  # Reibung: Töne neben dem Akkord
			if w[pc] > 0.0 and pc != r and pc != te and pc != qu:
				sc -= w[pc] * (0.9 if pc in [(r + 1) % 12, (r + 7 - c[1]) % 12] else 0.4)  # die falsche Terz stört am meisten
		sc += gesamt[te] / g_max * 0.08 * sum  # Terz, die zur Tonart passt
		sc += 0.12 * sum if r == alt[0] and c[1] == alt[1] else 0.0
		sc += 0.5 * sum if r == schluss else 0.0
		sc += 0.35 * sum if r == tief else 0.0
		if sc > best_sc:
			best_sc = sc
			best = [r, c[1], q, sc]
	return best


# ---------------------------------------------------------------- Begleitung für Rollen, die in der Datei fehlen

static func _begleitung(teile: Dictionary, alles: Array, sch: PackedInt32Array, akk: PackedInt32Array, ende: int) -> void:
	var nb := sch.size() / 4
	var takt := _takt_nr(sch)
	var klingt := {}
	for b in _belegt(alles, sch):
		klingt[takt[b]] = true
	var erst: int = alles.reduce(func(a, c): return a if a[0] < c[0] else c)[0]
	var fehlt := {}  # wer -> Takte, in denen er schon selbst etwas hat
	for w in [FRITZ, BONGO, RONNY, QUAKI, FINE]:
		var hat := {}
		for n in teile[w]:
			hat[takt[schlag_nr(sch, n[0])]] = true
		if hat.size() < 0.25 * klingt.size():
			fehlt[w] = hat
	var b := 0
	while b < nb:
		var e := b + 1
		while e < nb and sch[e * 4 + 2] == 0:
			e += 1
		var auftakt: bool = sch[b * 4 + 2] == 0 or (b == 0 and e + e - b < nb and sch[(e + e - b) * 4 + 2] == 0 and e - b < 3) or (erst - sch[b * 4]) * 2 > (e - b) * sch[b * 4 + 1]  # Lied beginnt erst am Ende des Takts
		if klingt.has(takt[b]) and not auftakt:
			var letzter: bool = e >= nb or sch[e * 4] >= ende - 60
			for w in fehlt:
				if not fehlt[w].has(takt[b]):
					_takt_fuellen(teile[w], w, sch, akk, b, 1 if letzter else e - b, takt[b])
		b = e


static func _takt_fuellen(z: Array, wer: int, sch: PackedInt32Array, akk: PackedInt32Array, b: int, n: int, takt: int) -> void:
	for i in n:
		var t := sch[(b + i) * 4]
		var d := sch[(b + i) * 4 + 1]
		var drei := sch[(b + i) * 4 + 3] == 1
		var halb := t + (d * 2 / 3 if drei else d / 2)  # zweite Hälfte des Schlags (Dreier: das dritte Achtel)
		var r: int = akk[(b + i) * 3]
		var terz: int = akk[(b + i) * 3 + 1]
		var qui: int = akk[(b + i) * 3 + 2]
		match wer:
			FRITZ:
				_fritz_schlag(z, i, n, t, d, halb, [in_lage(r, 40, 51), terz, qui], drei)
			RONNY:
				var g := in_lage(r, 28, 39)
				if i == 0:
					z.append([t, g, d * (1 if n < 4 else 2) - 40, 100])
				elif (n != 3 and i == n / 2) or (n == 3 and i == 2 and takt % 2 == 1):
					z.append([t, g + 12 if takt % 2 == 0 and n > 2 else g + qui, d - 40, 84])
				if n == 4 and i == 1 and not drei:
					z.append([halb, g, d / 2 - 30, 66])
			BONGO:
				_bongo_schlag(z, i, n, t, halb, takt)
			QUAKI:
				if i == 0 and takt % 8 == 0 and n > 1:
					z.append([t, BECKEN, d, 60])
				z.append([t, RASSEL, d / 2, 58 if i % 2 == 0 else 84])
				if drei:
					z.append([t + d / 3, RASSEL, d / 3, 48])
				z.append([halb, RASSEL, d / 2, 66])
			FINE:
				var g := in_lage(r, 60, 71)
				var lauf := [g, g + qui, g + 12, g + 12 + terz]
				if n == 1:
					z.append([t, g, d * 3, 76])
				elif takt % 2 == 0 or i > 0:
					z.append([t, lauf[(i * 2) % 4], d / 2, 78 if i == 0 else 64])
					z.append([halb, lauf[(i * 2 + 1) % 4], d / 2, 60])


## Griff mit fünf Saiten: Abschlag von tief nach hoch, Aufschlag nur über die hohen drei
static func _fritz_schlag(z: Array, i: int, n: int, t: int, d: int, halb: int, ak: Array, drei: bool) -> void:
	var g: int = ak[0]
	var griff := [g, g + ak[2], g + 12, g + 12 + ak[1], g + 12 + ak[2]]
	if i == 0 or drei or (n == 4 and i == 2):
		for k in 5:
			z.append([t + 12 * k, griff[k], d * (2 if n > 1 else 4), 92 if i == 0 else 78])
	elif n != 4 or i == 3:
		for k in 3:
			z.append([(halb if n == 4 else t) + 10 * k, griff[4 - k], d, (62 if n == 4 else 70) | AUF])


static func _bongo_schlag(z: Array, i: int, n: int, t: int, halb: int, takt: int) -> void:
	if takt % 4 == 3 and i >= n - 2 and n > 2:  # Wirbel am Ende jeder vierten Zeile: von oben nach unten
		z.append([t, HOCH if i == n - 2 else MITTE, 100, 84])
		z.append([halb, MITTE if i == n - 2 else TIEF, 100, 90])
		return
	if i == 0:
		z.append([t, CONGA, 200, 100])
		if n == 1:
			return
	elif n == 4 and i == 2:
		z.append([t, TIEF, 150, 88])
	elif n == 4 and i == 1:
		z.append([t, BLOCK, 80, 56])
	else:
		z.append([t, HOCH, 120, 78 if i % 2 == 1 else 68])
	if (n == 4 and i == 1) or (n < 4 and i == n - 1):
		z.append([halb, MITTE, 100, 74])
	elif n == 4 and i == 3:
		z.append([halb, HOCH if takt % 2 == 0 else SLAP, 100, 70])


# ---------------------------------------------------------------- zusammenbauen

static func _fertig(teile: Dictionary, lied: Dictionary) -> void:
	teile[FRITZ] = _griffe(teile[FRITZ], lied.schlag)
	for w in [TIKI, ROSI, RONNY]:
		teile[w] = _einstimmig(teile[w], w == RONNY)
	var alle := []
	for w in teile:
		var nt: Array = teile[w]
		nt.sort_custom(func(a, b): return a[0] < b[0])
		var ab := PackedInt32Array()  # Strecken, in denen er spielt (Lücken ab 2,6 s = er setzt sichtbar aus)
		for n in nt:
			alle.append([n[0], w, n[1], n[2], n[3]])
			if ab.is_empty() or n[0] > ab[-1] + 2600:
				ab.append_array([n[0], n[0] + n[2]])
			else:
				ab[-1] = maxi(ab[-1], n[0] + n[2])
		lied.aktiv[w] = ab
	alle.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2] < b[2]))
	for a in alle:
		lied.ev.append_array(a)
		if a[4] & LEAD:
			lied.mel.append_array([a[0], a[2]])


## Fritz hat fünf freie Saiten: je Anschlag höchstens fünf verschiedene Töne (tiefster und die oberen bleiben)
static func _griffe(nt: Array, sch: PackedInt32Array) -> Array:
	nt.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out := []
	var i := 0
	while i < nt.size():
		var gr := {}
		var j := i
		while j < nt.size() and nt[j][0] - nt[i][0] < 70:
			if not gr.has(nt[j][1]):
				gr[nt[j][1]] = nt[j]
			j += 1
		var hoehen := gr.keys()
		hoehen.sort()
		while hoehen.size() > 5:
			hoehen.remove_at(1)
		var s := schlag_nr(sch, nt[i][0] + 30)
		var f := float(nt[i][0] - sch[s * 4]) / sch[s * 4 + 1]
		for h in hoehen:
			var n: Array = gr[h]
			if n[3] & ECHT and f > 0.3 and f < 0.8:
				n[3] |= AUF
			out.append(n)
		i = j
	return out


## Flöte, Stimme und Bass können nur einen Ton zugleich: der neue Ton beendet den alten, bei gleichem Beginn gewinnt oben (Bass: unten)
static func _einstimmig(nt: Array, unten: bool) -> Array:
	nt.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if unten else a[1] > b[1]))
	var out := []
	for n in nt:
		if not out.is_empty():
			var v: Array = out[-1]
			if n[0] - v[0] < 45:
				continue
			v[2] = mini(v[2], n[0] - v[0])
		out.append(n)
	return out


## Nur eine Gitarre (gitarre.gd): Melodie und Akkorde als [ms, wer, Note, Dauer, Anschlag|Merker]*
static func gitarre(lied: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ev: PackedInt32Array = lied.ev
	for i in ev.size() / FELD:
		var m := ev[i * FELD + 4]
		if ev[i * FELD + 1] == FRITZ or m & LEAD:
			var n := ev[i * FELD + 2]
			out.append_array([ev[i * FELD], ev[i * FELD + 1], in_lage(n, 60, 83) if m & LEAD else n, ev[i * FELD + 3], m])
	return out


# ---------------------------------------------------------------- Hände

## Eine Hand mit ihren Schlägen: wann war der letzte, wann kommt der nächste? So hebt sie rechtzeitig und trifft genau mit dem Ton
class Hand:
	var t := PackedInt32Array()    # ms
	var w := PackedInt32Array()    # Note oder Merker dazu
	var d := PackedInt32Array()    # Dauer
	var i := 0                     # so viele sind schon gespielt
	var seit := 99999              # ms seit dem letzten Schlag
	var bis := 99999               # ms bis zum nächsten
	var frei := -99999             # Schlag außer der Reihe (Radio, Vertretung), in Uhr-ms

	func dazu(ms: int, wert: int, dauer: int) -> void:
		t.append(ms)
		w.append(wert)
		d.append(dauer)

	func lauf(now: int) -> void:
		while i < t.size() and t[i] <= now:
			i += 1
		seit = mini(now - t[i - 1] if i > 0 else 99999, Time.get_ticks_msec() - frei)
		bis = t[i] - now if i < t.size() else 99999

	func wert(sonst := 0) -> int:
		return w[i - 1] if i > 0 else sonst

	func naechster(sonst := 0) -> int:
		return w[i] if i < w.size() else wert(sonst)

	func klingt() -> bool:
		return i > 0 and seit < d[i - 1]

	## 0 = Hand ist gerade unten (Treffer), 1 = ganz oben
	func hoehe(hoch_ms := 150) -> float:
		return sin(clampf(minf(seit, bis) / float(hoch_ms), 0.0, 1.0) * PI * 0.5)

	## Schlaghand der Gitarre: 1 = über den Saiten, 0 = darunter. Abschlag geht nach unten, Aufschlag (Merker AUF) nach oben
	func strich() -> float:
		var ziel := 1.0 if wert() & AUF else 0.0
		var start := 0.0 if naechster() & AUF else 1.0
		if seit < 110:
			return lerpf(1.0 - ziel, ziel, smoothstep(0.0, 1.0, seit / 110.0))
		return lerpf(ziel, start, smoothstep(0.0, 1.0, clampf(1.0 - bis / 190.0, 0.0, 1.0)))
