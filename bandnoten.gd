extends RefCounted
## Update 184 Mitspielen: macht aus der Stimme eines Musikers (bandsatz.gd) eine Notenbahn mit vier Saiten und zählt, was getroffen wird.
## bahn():  [[ms, Saite, Haltezeit ms (0 = kurz), golden, zweite Saite oder -1, Ton, Tonlänge, Pause der Band], ...] nach Zeit sortiert. Auf jedem Rechner gleich.
## Lauf:    ein Spieler auf seiner Bahn. Rechnet nur, zeigt nichts (bandbahn.gd) und spielt nichts (bandheld.gd), deshalb leicht zu prüfen.

const SATZ := preload("res://bandsatz.gd")
const ART := preload("res://bandart.gd")
const ABSTAND := [480, 400, 235, 200]   # so weit liegen zwei Noten je Stufe mindestens auseinander (ms)
const GERUEST := 640        # Runde 212: mit diesem Abstand bleibt nur das Gerüst des Liedes übrig, das spielt man auf jeder Stufe
static var LEICHT := [0.85, 1.1] # so viele Scheiben in der Sekunde hat die leichteste Stufe, wenn das Lied genug Töne hat
const SCHWER_AB := 1.3      # und so viele die schwerste mindestens, auch in einem ganz langsamen Lied
const LUFT := 290           # so viel Platz (ms) hat ein dazugespielter Ton zu beiden Seiten
static var TAKT_ZUERST := [2, 0, 3, 1]  # von vier Takten wird erst der zweite voller, dann der vierte, der erste, der dritte
const STUFEN := 4
const ZUGLEICH := 60        # so nah beieinander ist ein Anschlag
const HALTEN_AB := 620      # so lange Töne hält man
const HALTEN_MIN := 420
const LUECKE := 5000        # hat die Stimme länger Pause, spielt man die Melodie mit
const DOPPEL_FREI := 380    # vor und nach einer Doppelnote
const GOLD_AB := 5000        # Runde 207: goldene Stellen liegen bei allen Instrumenten zur selben Zeit: ab hier (ms), so lange, mit so viel Pause
const GOLD_LANG := 1800
const GOLD_PAUSE := 6000
## Update 198: wer nicht im Satz steht, aber mitspielt. Ab DAZU die Leute aus bandsuche.gd (Dudo, Ivo, Hanni ...), ab HOLZ + Zone ein Instrument
## aus der Klangwerkstatt. Ihre Bahn kommt aus der Stimme eines anderen: Dudo schlägt mit Bongo, die anderen spielen an der Melodie entlang
const DAZU := 10
const HOLZ := 100
const MIT := {10: SATZ.BONGO, 15: SATZ.RONNY}      # Pauke und Tuba gehen mit Trommel und Bass
const UEBER := {11: true, 12: false, 14: true}     # über oder unter der Melodie, sonst die Melodie selbst


## Die meisten Lieder sind nur 15 Sekunden lang. Spielt jemand mit, kommen so viele Strophen, dass es rund eine Minute dauert
const LANG := 60000
static func laenger(data: PackedInt32Array) -> PackedInt32Array:
	var ende := 0
	var ton_ende := 0
	for i in data.size() / 3:
		var bis := data[i * 3 + 1] + data[i * 3 + 2]
		if data[i * 3] & SATZ.META:
			ende = maxi(ende, bis)
		else:
			ton_ende = maxi(ton_ende, data[i * 3 + 1])
	if ende <= ton_ende:
		ende = ton_ende + 600
	if ende < 2000 or ende >= LANG * 0.75:
		return data
	var out := PackedInt32Array()
	for k in ceili(float(LANG) / ende):
		var teil := data.slice(0, data.size() / 3 * 3)
		for i in range(1, teil.size(), 3):
			teil[i] += k * ende
		out.append_array(teil)
	return out


static func bahn(lied: Dictionary, wer: int, stufe: int, ab := 0) -> Array:
	if lied.is_empty():
		return []
	var art: Dictionary = ART.fuer(wer)
	var gap: int = ABSTAND[clampi(stufe, 0, STUFEN - 1)]
	var roh := auswahl(lied, wer, stufe)
	var norm := roh.size()
	if art.get("akk", false) or art.has("anteil"):
		var l := _staffeln(ART.laeufe(lied) if art.get("akk", false) else roh, lied, clampi(stufe, 0, STUFEN - 1), maxi(8, int(norm * art.get("anteil", 1.0))))
		if not art.has("anteil") or ART._platz(l, ART.LANG) >= l.size() * 0.3:  # schnelles Lied: waehlen schafft den Platz für die langen Töne selbst
			roh = l
	var wahl: Array = ART.waehlen(art, roh, lied.schlag, gap, norm, _ausduennen)
	var saiten: PackedInt32Array = ART.saiten(art, wahl, _saiten(wahl, wer), lied)
	if art.get("akk", false):
		ART.toene(wahl, saiten, lied)
	var out := []
	var seit := 9
	var frei: int = ART.doppel_frei(art, stufe, DOPPEL_FREI)
	for i in wahl.size():
		var a: Dictionary = wahl[i]
		var vor: int = a.t - wahl[i - 1].t if i > 0 else 99999
		var nach: int = wahl[i + 1].t - a.t if i + 1 < wahl.size() else 99999
		var halt: int = ART.halten(art, a.d, nach - 260, i, HALTEN_AB)
		var zwei := -1
		seit += 1
		if mini(vor, nach) >= frei and ART.doppelt(art, a.gewicht, clampi(stufe, 0, STUFEN - 1), seit):
			seit = 0
			zwei = ART.partner(art, saiten[i])
			halt = 0
		if halt < HALTEN_MIN:
			halt = 0
		out.append([a.t, saiten[i], halt, false, zwei, a.n, maxi(a.d, halt), a.get("frei", false)])
	var frei_ := freie(lied.schlag)
	out = out.filter(func(e): return e[0] >= ab and not frei_.any(func(o): return e[0] >= o[0] and e[0] < o[1]))
	for o in frei_:
		for e in out:
			if e[0] < o[0] and e[0] + e[2] > o[0] - 60:  # langer Ton: hört auf, bevor man frei spielt
				e[2] = o[0] - 60 - e[0] if o[0] - 60 - e[0] >= HALTEN_MIN else 0
	for o in stellen(lied.schlag):
		for e in out:
			e[3] = e[3] or e[0] >= o[0] and e[0] < o[1]
	return out


## Goldene Stellen im Lied: [[von, bis], ...], immer ganze Takte
static func stellen(sch: PackedInt32Array) -> Array:
	var out := []
	var von := -1
	var frei := GOLD_AB
	var eins := 0
	for i in sch.size() / 4:
		var t := sch[i * 4]
		if sch[i * 4 + 2] != 1 and t - eins < 4000:
			continue
		eins = t
		if von >= 0 and t - von >= GOLD_LANG:
			out.append([von - 40, t - 40])
			frei = t + GOLD_PAUSE
			von = -1
		if von < 0 and t >= frei:
			von = t
	return out


## Runde 215: Hier kommt keine Scheibe, man spielt, was man will (bandfrei.gd): die Pause zwischen zwei goldenen Stellen kurz nach der Mitte.
## Lange Lieder haben zwei davon. [[von, bis], ...], immer ganze Takte, bei allen Instrumenten zur selben Zeit
static func freie(sch: PackedInt32Array) -> Array:
	var o := stellen(sch)
	if o.size() < 3:
		return []
	var out := []
	for x in ([0.3, 0.7] if sch[-4] > 100000 else [0.55]):
		var i := clampi(int(x * o.size()), 0, o.size() - 2)
		out.append([o[i][1], o[i + 1][0]])
	return out


## Töne eines Musikers, gleichzeitige zusammengefasst: {t, n (oberster Ton), d}
static func _anschlaege(lied: Dictionary, wer: int) -> Array:
	var out := []
	if wer >= DAZU and not MIT.has(wer):
		return _an_der_melodie(lied, wer)
	wer = MIT.get(wer, wer)
	var ev: PackedInt32Array = lied.ev
	for i in ev.size() / SATZ.FELD:
		if ev[i * SATZ.FELD + 1] != wer:
			continue
		var t := ev[i * SATZ.FELD]
		var n := ev[i * SATZ.FELD + 2]
		var d := ev[i * SATZ.FELD + 3]
		if not out.is_empty() and t - out[-1].t < ZUGLEICH:
			out[-1].n = maxi(out[-1].n, n)
			out[-1].d = maxi(out[-1].d, d)
		else:
			out.append({"t": t, "n": n, "d": d, "auf": ev[i * SATZ.FELD + 4] & SATZ.AUF != 0})
	return out


static func _an_der_melodie(lied: Dictionary, wer: int) -> Array:
	var out := []
	var mel: PackedInt32Array = lied.mel
	for i in mel.size() / 2:
		var t := mel[i * 2]
		var n := mel[i * 2 + 1]
		if not out.is_empty() and t - out[-1].t < ZUGLEICH:
			continue
		if UEBER.has(wer) and not lied.akk.is_empty():
			var a: int = SATZ.schlag_nr(lied.schlag, t + 5) * 3
			n = load("res://bandsuche.gd").begleitung(n, [lied.akk[a], lied.akk[a + 1], lied.akk[a + 2]], UEBER[wer])
		out.append({"t": t, "n": n, "d": mini(mel[i * 2 + 2] - t, 1800) if i * 2 + 2 < mel.size() else 700, "auf": false})
	return out


static func _pausen_fuellen(l: Array, lied: Dictionary) -> Array:
	var mel: PackedInt32Array = lied.mel
	var out := []
	var k := 0
	var alt := 0
	for i in l.size() + 1:
		var t: int = l[i].t if i < l.size() else int(lied.ende)
		if t - alt > LUECKE:
			while k < mel.size() and mel[k] < t - 400:
				if mel[k] > alt + 400 and (out.is_empty() or mel[k] - out[-1].t >= ZUGLEICH):
					var d := mini(mel[k + 2] - mel[k], 1600) if k + 2 < mel.size() else 400
					out.append({"t": mel[k], "n": mel[k + 1], "d": d, "auf": false, "frei": true})
				k += 2
		if i < l.size():
			out.append(l[i])
			alt = maxi(alt, t + l[i].d)
			while k < mel.size() and mel[k] <= t:
				k += 2
	return out


## Was dieser Musiker auf dieser Stufe zu tun hat, noch ohne die Eigenart vom Instrument (bandart.gd)
static func auswahl(lied: Dictionary, wer: int, stufe: int) -> Array:
	return _staffeln(_pausen_fuellen(_anschlaege(lied, wer), lied), lied, clampi(stufe, 0, STUFEN - 1))


## Runde 212: vorher entschied nur der Abstand. Zwischen zwei Stufen kam je nach Tempo gar nichts dazu oder gleich das Dreifache.
## Jetzt wächst die Zahl der Scheiben in gleichen Schritten vom Gerüst bis zu allem, was der Musiker spielt. genau: so viele sollen es sein, 0 = nach Stufe
static func _staffeln(l: Array, lied: Dictionary, stufe: int, genau := 0) -> Array:
	var sek: float = lied.ende / 1000.0
	var alles := _ausduennen(l, lied.schlag, ABSTAND[-1])
	if genau == 0 and alles.size() < SCHWER_AB * sek:
		l = _dazwischen(l, lied, int(SCHWER_AB * sek) - alles.size())
		alles = _ausduennen(l, lied.schlag, ABSTAND[-1])
	var geruest := {}
	for a in _ausduennen(l, lied.schlag, GERUEST):
		geruest[a.t] = true
	var leicht := minf(alles.size(), clampf(geruest.size(), LEICHT[0] * sek, LEICHT[1] * sek))
	var soll := genau if genau > 0 else roundi(leicht * pow(alles.size() / maxf(1.0, leicht), float(stufe) / (STUFEN - 1)))
	var out := _ausduennen(l, lied.schlag, ABSTAND[stufe])
	var weg := {}
	var reihe := range(out.size())
	var rang := {}
	var takt := []
	for i in lied.schlag.size() / 4:
		takt.append((takt[-1] if i > 0 else 0) + int(i > 0 and lied.schlag[i * 4 + 2] == 1))
	for i in out.size():
		rang[i] = (100.0 if geruest.has(out[i].t) else 0.0) + out[i].gewicht * 10.0 - (TAKT_ZUERST.find(takt[SATZ.schlag_nr(lied.schlag, out[i].t + 40)] % 4) if not takt.is_empty() else 0)
	reihe.sort_custom(func(x, y): return rang[x] < rang[y] if rang[x] != rang[y] else x < y)
	for i in reihe.slice(0, maxi(0, out.size() - soll)):
		weg[i] = true
	return range(out.size()).filter(func(i): return not weg.has(i)).map(func(i): return out[i])


## Sehr langsames Lied: auf freien halben Schlägen spielt man Töne aus dem Akkord dazu, sie kommen vom Finger
static func _dazwischen(l: Array, lied: Dictionary, n: int) -> Array:
	var frei := []
	var k := 0
	for a in ART.laeufe(lied):
		while k < l.size() and l[k].t < a.t - LUFT:
			k += 1
		if k >= l.size() or l[k].t > a.t + LUFT:
			frei.append(a)
	if lied.akk.is_empty() or frei.is_empty():
		return l
	var out := l.duplicate()
	var je := maxf(1.0, float(frei.size()) / maxi(1, n))
	for i in mini(n, frei.size()):
		var a: Dictionary = frei[int(i * je)]
		var b: int = SATZ.schlag_nr(lied.schlag, a.t + 5) * 3
		out.append({"t": a.t, "n": 57 + posmod(lied.akk[b] - 57, 12) + [0, lied.akk[b + 1], lied.akk[b + 2]][i % 3], "d": 400, "auf": false, "frei": true})
	out.sort_custom(func(x, y): return x.t < y.t)
	return out


## Was auf einem Schlag liegt, bleibt zuerst übrig
static func _ausduennen(l: Array, sch: PackedInt32Array, gap: int) -> Array:
	for a in l:
		var i: int = SATZ.schlag_nr(sch, a.t + 40)
		var ort: float = float(a.t - sch[i * 4]) / maxf(1.0, sch[i * 4 + 1]) if sch.size() > 0 else 0.0
		var g := 0.0
		if absf(ort) < 0.12:
			g = 3.0 if sch.size() > 0 and sch[i * 4 + 2] == 1 else 2.0
		elif absf(ort - 0.5) < 0.12:
			g = 1.0
		a["gewicht"] = g
	var reihe := range(l.size())
	reihe.sort_custom(func(x, y): return l[x].gewicht > l[y].gewicht if l[x].gewicht != l[y].gewicht else x < y)
	var zeiten := PackedInt32Array()
	for x in reihe:
		var t: int = l[x].t
		var p := zeiten.bsearch(t)
		if (p > 0 and t - zeiten[p - 1] < gap) or (p < zeiten.size() and zeiten[p] - t < gap):
			continue
		zeiten.insert(p, t)
	var out := []
	for a in l:
		var p := zeiten.bsearch(a.t)
		if p < zeiten.size() and zeiten[p] == a.t and (out.is_empty() or out[-1].t != a.t):
			out.append(a)
	return out


## Hohe Töne rechts, tiefe links, gemessen an den Nachbarn. Geht die Melodie hoch, geht auch die Bahn nach rechts
static func _saiten(l: Array, wer: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in l.size():
		var s := 0
		if MIT.get(wer, wer) == SATZ.BONGO and l[i].n in [SATZ.CONGA, SATZ.TIEF, SATZ.MITTE, SATZ.HOCH, SATZ.SLAP, SATZ.BLOCK]:
			s = {SATZ.CONGA: 0, SATZ.TIEF: 1, SATZ.MITTE: 2, SATZ.HOCH: 3, SATZ.SLAP: 2, SATZ.BLOCK: 3}[l[i].n]
		else:
			var hoehen := []
			for k in range(maxi(0, i - 7), mini(l.size(), i + 8)):
				if not l[k].n in hoehen:
					hoehen.append(l[k].n)
			hoehen.sort()
			s = int(4.0 * hoehen.find(l[i].n) / hoehen.size()) if hoehen.size() > 1 else 1 + int(l[i].t / 4000) % 2
			if l[i].auf:
				s = (s + 1) % 4
			if i > 0 and s == out[i - 1] and l[i].n != l[i - 1].n:
				s += 1 if l[i].n > l[i - 1].n else -1
				if s < 0 or s > 3:
					s = 1 if s < 0 else 2
		if i > 0 and s == out[i - 1] and l[i].t - l[i - 1].t < 230:
			s = s + 1 if s < 3 else 2
		out.append(s)
	return out


class Lauf:
	const FENSTER := 140.0
	const PERFEKT := 55.0
	const HAKEN := 400.0        # so lange darf ein Bild hängen, ohne dass ein Treffer verloren geht
	const DOPPEL := 110.0       # so weit dürfen die zwei Finger einer Doppelnote auseinander sein
	const GOLD_VOLL := 12       # so viele goldene Scheiben füllen das Glas, bei wenigen Scheiben (Horn) die Hälfte von allen
	var glas := GOLD_VOLL
	const HARZ_MS := 10000.0
	var noten: Array = []
	var st := PackedByteArray()  # je Note: 0 offen, 1 getroffen, 2 vorbei
	var i0 := 0                  # erste Note, die noch offen sein kann
	var halb := {}               # Doppelnote -> [Saite, ms]
	var haelt := {}              # Saite -> Note
	var punkte := 0.0
	var serie := 0
	var beste := 0
	var treffer := 0
	var perfekt := 0
	var daneben := 0
	var gold := 0
	var harz_bis := -1.0
	var voll := true             # die eigene Stimme ist zu hören
	var t_alt := 0.0

	func _init(n: Array) -> void:
		noten = n
		st.resize(n.size())
		glas = clampi(n.filter(func(e): return e[3]).size() / 2, 4, GOLD_VOLL)

	func mal() -> int:
		return clampi(1 + serie / 10, 1, 4)

	func harz(t: float) -> bool:
		return t < harz_bis

	func harz_voll(t: float) -> bool:
		return gold >= glas and not harz(t)

	func fuellung(t: float) -> float:
		return clampf((harz_bis - t) / HARZ_MS, 0.0, 1.0) if harz(t) else minf(1.0, gold / float(glas))

	func zuenden(t: float) -> bool:
		if not harz_voll(t):
			return false
		gold = 0
		harz_bis = t + HARZ_MS
		return true

	## Taste gedrückt: [was, Note]. was: "perfekt", "gut", "halb" (die zweite Saite fehlt noch), "leer"
	func druck(s: int, t: float) -> Array:
		var best := -1
		var bd := FENSTER + 0.01
		var ab := clampf(t_alt, t - HAKEN, t)  # Runde 208: der Finger kam irgendwann seit dem letzten Bild. Hakt das Bild, zählt trotzdem der richtige Moment
		for i in range(i0, noten.size()):
			if noten[i][0] - t > FENSTER:
				break
			var d := maxf(maxf(ab - noten[i][0], noten[i][0] - t), 0.0)
			if st[i] == 0 and (noten[i][1] == s or noten[i][4] == s) and not (halb.has(i) and halb[i][0] == s) and d < bd:
				bd = d
				best = i
		if best < 0:
			serie = 0
			return ["leer", -1]
		if noten[best][4] >= 0 and not (halb.has(best) and t - halb[best][1] <= DOPPEL):
			halb[best] = [s, t]
			return ["halb", best]
		halb.erase(best)
		st[best] = 1
		treffer += 1
		serie += 1
		beste = maxi(beste, serie)
		voll = true
		if noten[best][3] and not harz(t):
			gold += 1
		if bd <= PERFEKT:
			perfekt += 1
		punkte += (75.0 if bd <= PERFEKT else 50.0) * (2.0 if noten[best][4] >= 0 else 1.0) * mal() * (2.0 if harz(t) else 1.0)
		if noten[best][2] > 0:
			haelt[s] = best
		return ["perfekt" if bd <= PERFEKT else "gut", best]

	## Läuft das Lied für mich gerade? Davor und danach klackt eine Taste nur
	func im_lied(t: float) -> bool:
		return not noten.is_empty() and t > noten[0][0] - 1200.0 and t < noten[-1][0] + noten[-1][2] + 300.0

	func los(s: int) -> void:
		haelt.erase(s)

	## Zeit läuft weiter, gibt die gerade verpassten Noten zurück
	func lauf(t: float) -> Array:
		var weg := []
		for s in haelt.keys():
			var e: Array = noten[haelt[s]]
			var bis := minf(t, e[0] + e[2])
			punkte += maxf(0.0, bis - maxf(t_alt, e[0])) * 0.05 * mal() * (2.0 if harz(t) else 1.0)
			if t >= e[0] + e[2]:
				haelt.erase(s)
		t_alt = t
		while i0 < noten.size() and (st[i0] != 0 or t - noten[i0][0] > FENSTER):
			if st[i0] == 0:
				verpasst(i0)
				weg.append(i0)
			i0 += 1
		return weg

	## Bahn eines anderen Spielers: was er trifft, sagt er selbst (bandheld.gd tat), hier läuft nur die Zeit
	func fern(t: float) -> void:
		for s in haelt.keys():
			if t >= noten[haelt[s]][0] + noten[haelt[s]][2]:
				haelt.erase(s)
		while i0 < noten.size() and t - noten[i0][0] > 1500.0:
			i0 += 1

	func verpasst(i: int) -> void:
		st[i] = 2
		halb.erase(i)
		daneben += 1
		serie = 0
		voll = false

	func quote() -> float:
		return float(treffer) / maxf(1.0, noten.size())

	func sterne() -> int:
		return sterne_fuer(quote())

	static func sterne_fuer(q: float) -> int:
		return 5 if q >= 0.93 else (4 if q >= 0.82 else (3 if q >= 0.66 else (2 if q >= 0.45 else 1)))


# ---------------------------------------------------------------- Prüfen

static func pruefe_bahn(name_: String, b: Array, stufe: int) -> Array:
	var f := []
	for i in b.size():
		var e: Array = b[i]
		if e[1] < 0 or e[1] > 3 or e[4] > 3 or e[4] == e[1]:
			f.append("bandheld %s Saite %s" % [name_, e])
		if i > 0 and e[0] - b[i - 1][0] < ABSTAND[stufe]:
			f.append("bandheld %s zu eng bei %d" % [name_, e[0]])
		if i > 0 and b[i - 1][2] > 0 and b[i - 1][0] + b[i - 1][2] > e[0] - 200:
			f.append("bandheld %s hält in die nächste Note bei %d" % [name_, e[0]])
		if f.size() > 3:
			break
	return f


## Ein Lied durchspielen. art: "alles" trifft (mit Zittern), "nichts" drückt nie, "wild" hämmert auf alles
static func spieler(b: Array, art: String) -> Lauf:
	var l := Lauf.new(b.duplicate(true))
	if b.is_empty():
		return l
	var t := 0.0
	var i := 0
	while t < b[-1][0] + b[-1][2] + 500.0:
		if art == "alles":
			while i < b.size() and b[i][0] <= t:
				for s in haelt_weg(l):
					l.los(s)
				l.druck(b[i][1], t)
				if b[i][4] >= 0:
					l.druck(b[i][4], t + 5.0)
				i += 1
			if l.harz_voll(t):
				l.zuenden(t)
		elif art == "wild":
			l.druck(int(t / 90.0) % 4, t)
		l.lauf(t)
		t += 16.0 if art != "wild" else 90.0
	return l


static func haelt_weg(l: Lauf) -> Array:
	return l.haelt.keys()


## Alle Lieder, alle Stimmen, alle Stufen. dazu: [[Name, Noten]], mehr: auch die Dateien der Bibliothek
static func selbsttest(stimmen: Array, mehr := false, dazu := []) -> Array:
	var f := []
	var J = load("res://jukebox.gd")
	var lieder := dazu.duplicate()
	for s in J.SONGS:
		lieder.append([str(s.t), J.text_notes(s.n, s.bpm)])
	for d in DirAccess.get_files_at("res://lieder") if mehr else PackedStringArray():
		if d.ends_with(".mid"):
			lieder.append([d, SATZ.lesen(FileAccess.get_file_as_bytes("res://lieder/" + d))])
	for x in lieder:
		var lied: Dictionary = SATZ.satz(SATZ.auspacken(SATZ.packen(laenger(x[1]))))
		for w in stimmen:
			var alt := 0
			var zahlen := []
			for stufe in STUFEN:
				var b := bahn(lied, w, stufe)
				var name_ := "%s Stimme %d Stufe %d" % [x[0], w, stufe]
				f.append_array(pruefe_bahn(name_, b, stufe))
				zahlen.append(b.size())
				if b.size() < 8 or b.size() < alt * 0.8:  # mit langen Tönen ist auf schweren Stufen auch einmal etwas weniger los
					f.append("bandheld %s nur %d Noten (vorher %d)" % [name_, b.size(), alt])
				alt = b.size()
				if stufe in [0, 3] and not b.is_empty():
					var gut := spieler(b, "alles")
					var nix := spieler(b, "nichts")
					if gut.sterne() != 5 or gut.treffer != b.size() or gut.punkte <= 0.0:
						f.append("bandheld %s: alles getroffen gibt %d Sterne, %d von %d" % [name_, gut.sterne(), gut.treffer, b.size()])
					if nix.treffer != 0 or nix.sterne() != 1 or nix.daneben != b.size() or nix.voll:
						f.append("bandheld %s: nichts gedrückt %d" % [name_, nix.treffer])
			if mehr:
				print("BAHN %-38s Stimme %d Noten je Stufe %s, %d s" % [x[0], w, zahlen, int(lied.ende) / 1000])
	return f
