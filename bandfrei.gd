extends Node
## Runde 215: Frei spielen mitten im Lied. Für ein paar Takte (bandnoten.freie) kommen keine Scheiben. Jeder Druck zählt und klingt gut, weil er
## einen Ton aus dem Akkord bekommt, den die Band gerade spielt. Der eigene Musiker macht so lange Pause. Danach feiert das Publikum.
## Hängt unter bandheld.gd (b). Jeder rechnet nur für sich, die anderen hören und sehen die Töne über tat (FREI).

const BN := preload("res://bandnoten.gd")
const SATZ := preload("res://bandsatz.gd")
const VORHER := 1500.0          # so lange vorher steht es da
const RAND := 350.0             # so früh oder spät zählt ein Druck noch dazu
const ENG := 90                 # schneller als so viele ms zählt niemand
const VOLL := 14                # so viele Töne füllen die Freude vom Publikum
const PUNKTE_BIS := 24          # mehr Töne geben keine Punkte mehr
const FEIER_MS := 3200

var main: Node
var fk: Node
var b: Node
var key := -1
var orte: Array = []
var stelle := -1                # in dieser freien Stelle spiele ich gerade
var n := 0
var saiten := {}
var letzt := -9999
var letzte := -1
var oft := 0
var mitte := 60                 # so hoch spielt mein Instrument sonst
var feier_bis := 0
var laut_ms := 0


func _lied() -> void:
	if key == main.juke.start_ms:
		return
	key = main.juke.start_ms
	orte = BN.freie(main.juke.lied.get("schlag", PackedInt32Array()))
	stelle = -1
	n = 0


## In welcher freien Stelle liegt diese Zeit? -1 = keine
func welche(t: float, davor := 0.0, danach := 0.0) -> int:
	if not main.juke.playing or main.juke.auto or b.ueb or main.juke.lied.is_empty():   # der Satz kommt erst aus dem Hintergrund, sonst merkt sich _lied "keine Stelle"
		return -1
	_lied()
	for i in orte.size():
		if t >= orte[i][0] - davor and t < orte[i][1] + danach:
			return i
	return -1


func feiert() -> bool:
	return Time.get_ticks_msec() < feier_bis


## So hoch spielt dieses Instrument in diesem Lied: die Mitte seiner Töne
static func hoehe(noten: Array) -> int:
	var h := noten.map(func(e): return int(e[5]))
	h.sort()
	return h[h.size() / 2] if not h.is_empty() else 60


## Der Ton zu dieser Saite: links der Grundton, nach rechts Terz, Quinte, Oktave. Wer schnell auf derselben Saite bleibt, klettert weiter
static func ton(lied: Dictionary, w: int, saite: int, t: float, um: int, mal: int) -> int:
	if w in [SATZ.BONGO, BN.DAZU]:
		return [SATZ.CONGA, SATZ.TIEF, SATZ.MITTE, SATZ.HOCH][saite]
	var akk: PackedInt32Array = lied.akk
	if akk.is_empty():
		return um
	var k: int = SATZ.schlag_nr(lied.schlag, int(t) + 60) * 3
	var leiter := [0, akk[k + 1], akk[k + 2], 12, 12 + akk[k + 1], 12 + akk[k + 2]]
	return um - 6 + posmod(akk[k] - um + 6, 12) + leiter[saite + [0, 1, 2, 1][mal % 4]]


## true: der Druck gehört zum freien Spiel
func druck(s: int, l: RefCounted) -> bool:
	var t: float = b.meine_zeit()
	var i := welche(t, RAND, -100.0)
	if i < 0 or t < orte[i][0] and l.noten.any(func(e): return absf(e[0] - t) < l.FENSTER):
		return false
	if i != stelle:
		_neu(i, l)
	if t - letzt < ENG:
		return true
	oft = oft + 1 if s == letzte and t - letzt < 420.0 else 0
	letzt = int(t)
	letzte = s
	n += 1
	saiten[s] = true
	fk.bandaxt.hacken()   # Runde 219
	if n <= PUNKTE_BIS:
		l.serie += 1
		l.beste = maxi(l.beste, l.serie)
		l.punkte += 50.0 * l.mal() * (2.0 if l.harz(t) else 1.0)
		b.anzeige.reihe(l)
	l.voll = true
	var ich: int = main._my_id()
	var p := ton(main.juke.lied, b.wer[ich][0], s, t, mitte, oft)
	klingt(ich, s, p)
	b.tat.rpc(b.FREI, s + p * 4, int(l.punkte), l.serie)
	if n == VOLL:   # mitten im Spielen jubelt es schon
		main.play_sfx("klatsch", main.drum_p, -5.0)
		feier_bis = Time.get_ticks_msec() + FEIER_MS
	return true


func _neu(i: int, l: RefCounted) -> void:
	stelle = i
	n = 0
	saiten = {}
	letzt = -9999
	letzte = -1
	mitte = hoehe(l.noten)


## Alle Rechner: der Ton kommt vom Finger, eine Scheibe fliegt über den Hals zur Band
func klingt(s: int, saite: int, p: int) -> void:
	if not b.bahnen.has(s) or not b.wer.has(s):
		return
	fk.bandshow.schlag(s)
	fk.bandshow.getroffen(s, p)
	fk.bandmehr.getroffen(s, saite)
	var w: int = b.wer[s][0]
	var bn: Node3D = b.bahnen[s].n
	bn.treffer(saite, true, false)
	bn.werfen(saite)
	if w >= BN.DAZU:
		b._eigener_ton(w, [0, saite, 0, false, -1, p, 420], bn.global_position + Vector3(0, 1, 0))
	elif main.bandspiel:
		main.bandspiel.klang_von(w, p, 420, 100 | SATZ.LEAD, 3.0)


## Jedes Bild, nur wer selbst spielt
func tick() -> void:
	if stelle < 0 or not main.juke.playing or key != main.juke.start_ms:
		return
	if b.meine_zeit() < orte[stelle][1]:
		return
	stelle = -1
	if n >= 4:
		gefeiert(main._my_id(), n >= 8 and saiten.size() >= 3)
		b.tat.rpc(b.FREI, -2 if n >= 8 and saiten.size() >= 3 else -1, int(b.pkt.get(main._my_id(), [0])[0]), b.serie())
		b.anzeige.wort("Das Publikum feiert dich!", 0)


## Alle Rechner: Klatschen, Konfetti, das Dschungel-Publikum tanzt wild. gross: viel gespielt und viele Saiten benutzt, dann springt auch die Band
func gefeiert(s: int, gross: bool) -> void:
	var jetzt := Time.get_ticks_msec()
	feier_bis = jetzt + FEIER_MS
	if gross:
		b.fest_bis = maxi(b.fest_bis, jetzt + FEIER_MS)
	if jetzt < laut_ms or b.headless:   # mehrere enden zugleich, geklatscht wird einmal
		return
	laut_ms = jetzt + 1500
	main.play_sfx("klatsch", main.drum_p, 0.0)
	var a: Transform3D = main.dorf.anker_xf()
	for z in ([-3.0, 3.0] if gross else [0.0]):
		main.confetti_at(a * Vector3(6.6, 2.6, z))
	if b.bahnen.has(s):
		main.chips(b.bahnen[s].n.global_position + Vector3(0, 1.3, 0), b.BAHN.GOLD, 16)


## Aus bandheld_bild.gd: gemalt wird nur um die freie Stelle herum
func malen(a: Control, g: Vector2) -> bool:
	var t: float = b.meine_zeit()
	var i := welche(t, VORHER)
	if i < 0:
		return false
	if fk.bandaxt.rufen(a, g):   # Runde 219
		return true
	var m := Vector2(g.x * 0.5, g.y * 0.2)
	if t < orte[i][0]:
		a._text(tr("Gleich spielst du, was du willst!"), m, 28 if main.mobile else 32, a.CREME, true)
		return true
	a._text(tr("Dein Bass-Solo! Der Boden bebt.") if fk.bandshow.solo_wer == main._my_id() else tr("Jetzt du! Alles klingt gut."), m, 30 if main.mobile else 38, a.GOLD, true)
	var voll := clampf((n if stelle == i else 0) / float(VOLL), 0.0, 1.0)
	var r := Rect2(m.x - 150, m.y + 20, 300, 16)
	a.draw_rect(r.grow(3), Color(0.2, 0.1, 0.04))
	a.draw_rect(r, Color(0.42, 0.27, 0.15))
	a.draw_rect(Rect2(r.position, Vector2(r.size.x * voll, r.size.y)), a.GOLD)
	var rest := clampf((orte[i][1] - t) / (orte[i][1] - orte[i][0]), 0.0, 1.0)
	a._text(tr("Freude im Publikum") if rest > 0.18 else tr("Gleich kommen wieder Scheiben!"), m + Vector2(0, 62), 18, a.CREME, true)
	return true


# ---------------------------------------------------------------- Prüfen

## Jeder Ton gehört zum Akkord und liegt nah an dem, was das Instrument sonst spielt. In der freien Stelle liegt keine Scheibe
static func pruefen(lieder: Array) -> Array:
	var f := []
	for x in lieder:
		var lied: Dictionary = SATZ.satz(SATZ.auspacken(SATZ.packen(BN.laenger(x[1]))))
		var frei := BN.freie(lied.schlag)
		if frei.is_empty():
			f.append("bandfrei: %s hat keine freie Stelle" % x[0])
		for o in frei:
			if o[1] - o[0] < 4500 or o[1] - o[0] > 11000:
				f.append("bandfrei: %s ist %d ms frei" % [x[0], o[1] - o[0]])
			for w in [SATZ.RONNY, SATZ.FRITZ, 103]:
				var noten := BN.bahn(lied, w, 2)
				if noten.any(func(e): return e[0] >= o[0] and e[0] < o[1] or e[0] < o[0] and e[0] + e[2] > o[0] + 100):
					f.append("bandfrei: %s Instrument %d hat Scheiben in der freien Stelle" % [x[0], w])
				var um := hoehe(noten)
				for k in 24:
					var t: float = lerpf(o[0], o[1] - 200, k / 23.0)
					var p := ton(lied, w, k % 4, t, um, k % 5)
					var a: int = SATZ.schlag_nr(lied.schlag, int(t) + 60) * 3
					if not posmod(p - lied.akk[a], 12) in [0, posmod(lied.akk[a + 1], 12), posmod(lied.akk[a + 2], 12)] or absi(p - um) > 26:
						f.append("bandfrei: %s falscher Ton %d um %d" % [x[0], p, um])
						break
	return f.slice(0, 6)
