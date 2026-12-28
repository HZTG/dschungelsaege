extends RefCounted
## Runde 207: prüft, dass sich alle Instrumente (bandart.gd) auf jedem Lied und jeder Stufe anders spielen und gut spielbar bleiben.
## Der Selbsttest nimmt ein paar Lieder, --bandarten (mit --host) alle und schreibt je Instrument eine Zeile ARTEN ins Protokoll

const BN := preload("res://bandnoten.gd")
const ART := preload("res://bandart.gd")
const SATZ := preload("res://bandsatz.gd")
const ANDERS := 0.15        # so viele Scheiben unterscheiden zwei Instrumente mindestens (Anteil, Zeit oder Saite oder lang oder doppelt)
const WENIG := 0.43         # Zahl der Scheiben gemessen an der Bahn ohne Eigenart, die freie Stelle (Runde 215) zählt dabei mit
const VIEL := 1.4


## lieder: [[Name, Noten]]
static func pruefen(lieder: Array, zeigen := false) -> Array:
	var f := []
	var summe := {}
	var nah := [2.0, ""]
	for x in lieder:
		var lied: Dictionary = SATZ.satz(SATZ.auspacken(SATZ.packen(BN.laenger(x[1]))))
		var alt := {}
		var gold: Array = BN.stellen(lied.schlag)
		if gold.size() < 5:
			f.append("bandart %s hat nur %d goldene Stellen" % [x[0], gold.size()])
		for stufe in BN.STUFEN:
			var bilder := {}
			for w in ART.ART:
				var b := BN.bahn(lied, w, stufe)
				var nm := "%s Instrument %d Stufe %d" % [x[0], w, stufe]
				f.append_array(_eine(nm, b, lied, w, stufe, int(alt.get(w, 0))))
				alt[w] = b.size()
				var stumm := gold.filter(func(o): return not b.any(func(e): return e[3] and e[0] >= o[0] and e[0] < o[1])).size()
				if stumm * 3 > gold.size():
					f.append("bandart %s hat an %d von %d goldenen Stellen nichts" % [nm, stumm, gold.size()])
				_zaehlen(summe, w, b, lied, _norm(lied, w, stufe) if zeigen else 1)
				var bild := {}
				for e in b:
					bild[e[0]] = e[1] + (4 if e[2] > 0 else 0) + (e[4] + 1) * 8
				for v in bilder:
					var a := _anders(bild, bilder[v])
					if a < nah[0]:
						nah = [a, "%s / %d" % [nm, v]]
					if a < ANDERS:
						f.append("bandart %s spielt sich wie %d (%.2f anders)" % [nm, v, a])
				bilder[w] = bild
	if zeigen:
		for w in summe:
			var s: Array = summe[w]
			print("ARTEN %3d %-8s %5.0f %% Scheiben  lang %3.0f %% (%4.0f ms)  doppelt %3.0f %%  starker Schlag %3.0f %%  Handwechsel %3.0f %%" % [w, ART.fuer(w).spur, 100.0 * s[0] / s[6], 100.0 * s[1] / s[0], s[2] / maxf(1.0, s[1]), 100.0 * s[3] / s[0], 100.0 * s[4] / s[0], 100.0 * s[5] / s[0]])
		print("ARTEN am ähnlichsten: %.2f %s" % nah)
	return f


static func _norm(lied: Dictionary, w: int, stufe: int) -> int:
	return BN.auswahl(lied, w, stufe).size()


static func _eine(nm: String, b: Array, lied: Dictionary, w: int, stufe: int, alt: int) -> Array:
	var f: Array = BN.pruefe_bahn(nm, b, stufe)
	var norm := _norm(lied, w, stufe)
	if b.size() < 8 or b.size() < norm * WENIG or b.size() > maxi(12, int(norm * VIEL)) or b.size() < alt * 0.8:
		f.append("bandart %s hat %d Scheiben statt %d (leichter: %d)" % [nm, b.size(), norm, alt])
	var leichter := _norm(lied, w, stufe - 1) if stufe > 0 else norm
	if norm < leichter or norm > leichter * 2.1 or stufe == 3 and norm <= _norm(lied, w, 0):   # Runde 212: "Jetzt kommen mehr Scheiben" muss stimmen, aber nie auf einmal das Dreifache
		f.append("bandart %s springt von %d auf %d Scheiben" % [nm, leichter, norm])
	if stufe == 3 and ART.fuer(w).has("nur") and b.size() < BN.bahn(lied, w, 0).size() * 1.1:   # Runde 215
		f.append("bandart %s hat kaum mehr Scheiben als auf der leichtesten Stufe (%d, %d)" % [nm, b.size(), BN.bahn(lied, w, 0).size()])
	var gleich := 0
	var doppelt := 0
	for i in b.size():
		var e: Array = b[i]
		if e[4] >= 0:
			doppelt += 1
			if (e[1] < 2) == (e[4] < 2):
				f.append("bandart %s Doppelscheibe für einen Daumen bei %d" % [nm, e[0]])
		gleich = gleich + 1 if i > 0 and e[0] - b[i - 1][0] < ART.ENG and e[1] / 2 == b[i - 1][1] / 2 else 0
		if gleich > 1:
			f.append("bandart %s drei schnelle für einen Daumen bei %d" % [nm, e[0]])
	if ART.fuer(w).get("doppel", 0) == 2 and doppelt < b.size() * (0.04 if stufe == 0 else 0.07) or ART.fuer(w).get("halt", 0) == 2 and b.filter(func(e): return e[2] > 0).size() < b.size() * 0.12:
		f.append("bandart %s merkt man nicht: %d doppelt, %d lang von %d" % [nm, doppelt, b.filter(func(e): return e[2] > 0).size(), b.size()])
	if stufe == 0 and doppelt * 4 > b.size():
		f.append("bandart %s %d Doppelscheiben auf der leichtesten Stufe" % [nm, doppelt])
	return f.slice(0, 3)


static func _anders(a: Dictionary, b: Dictionary) -> float:
	var g := 0
	for t in a:
		if b.get(t, -9) == a[t]:
			g += 1
	return 1.0 - float(g) / maxi(1, maxi(a.size(), b.size()))


## [Scheiben, lange, ms gehalten, doppelte, auf dem Schlag, Handwechsel, Scheiben ohne Eigenart]
static func _zaehlen(summe: Dictionary, w: int, b: Array, lied: Dictionary, norm: int) -> void:
	var s: Array = summe.get_or_add(w, [0, 0, 0, 0, 0, 0, 0])
	s[0] += b.size()
	s[6] += norm
	for i in b.size():
		var e: Array = b[i]
		s[1] += int(e[2] > 0)
		s[2] += e[2]
		s[3] += int(e[4] >= 0)
		var k: int = SATZ.schlag_nr(lied.schlag, e[0] + 40)
		s[4] += int(absi(e[0] - lied.schlag[k * 4]) < lied.schlag[k * 4 + 1] * 0.12)
		s[5] += int(i > 0 and e[1] / 2 != b[i - 1][1] / 2)
