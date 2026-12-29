extends Node
## Runde 216: Klang für die harten Lieder (bandlieder.gd "hart"). Verzerrte Gitarre, dröhnender Bass und hartes Schlagzeug aus einzelnen Tönen
## (klaenge/hart_*.ogg, gerechnet in art/klang/hart216.py). bandspiel.gd fragt zuerst hier (spielt).
## Alle Töne laufen durch einen Spieler mit vielen Stimmen. Jede Datei beginnt mit STILLE: der Ton startet etwas früher und trifft den Schlag genau,
## egal wie schnell das Bild läuft. Bei Doppel-Bassdrum hört man sonst jedes Bild.
## Am Anschlag steht, wie Fritz greift: bis STUMM abgedämpft, bis KLAR gezupft wie immer, ab SOLO ein einzelner Ton, dazwischen der volle Griff.

const SATZ := preload("res://bandsatz.gd")
const STILLE := 0.06
const VOR := 55                 # so viele ms im Voraus wird gestartet
const STUMM := 64
const KLAR := 77
const SOLO := 96
const GRIFFE := [36, 40, 44, 48, 52]
const TOENE := [57, 61, 65, 69, 73, 77, 81]
const BAESSE := [28, 32, 36, 40, 44, 48, 52]
const NAMEN := ["kick", "snare", "tom1", "tom2", "hut", "hutauf", "krach"]
## Abgestimmt in art/klang/hart_hoeren.py (Spektrum und Lautheit), dort dieselben Zahlen
const DB := {"o": -2.0, "m": -1.0, "l": -1.0, "b": -9.5, "kick": -13.0, "snare": -7.5, "tom": -11.5, "hut": -10.0, "hutauf": -11.0, "krach": -7.0, "bell": -11.0}
const FLOETE_LEISER := 5.0

var main: Node
var juke: Node
var an := false                 # das Lied, das gerade läuft, ist ein hartes
var klang := {}
var stimme: AudioStreamPlayer3D
var spur: AudioStreamPlaybackPolyphonic
var klingt := {}                # wer -> [Nummer, Ende ms, dB]: ein neuer Griff dämpft den alten
var aus := []                   # [Nummer, seit ms, dB] klingt gerade aus
var idx := 0
var zu_spaet := 0               # so viele Töne kamen nach ihrem Schlag (Prüfung)


static func hart(titel: String) -> bool:
	for s in preload("res://bandlieder.gd").SONGS:
		if s.get("hart", false) and s.t == titel:
			return true
	return false


func _ready() -> void:
	juke.los_gehts.connect(_neu)
	if DisplayServer.get_name() == "headless":
		return
	for k in GRIFFE:
		_laden("o%d" % k)
		_laden("m%d" % k)
	for k in TOENE:
		_laden("l%d" % k)
	for k in BAESSE:
		_laden("b%d" % k)
	for k in NAMEN:
		_laden(k)
	stimme = AudioStreamPlayer3D.new()
	stimme.stream = AudioStreamPolyphonic.new()
	(stimme.stream as AudioStreamPolyphonic).polyphony = 40
	stimme.unit_size = 14.0
	stimme.max_distance = 160.0
	stimme.max_db = 0.0
	stimme.bus = juke.band_bus()
	add_child(stimme)


func _laden(k: String) -> void:
	klang[k] = load("res://klaenge/hart_%s_0.ogg" % k)


func _neu() -> void:
	an = not juke.auto and hart(juke.title)
	idx = 0
	zu_spaet = 0
	if stimme == null:
		return
	if an:
		_stimme_an()
	elif spur:
		stimme.stop()
		spur = null
	klingt = {}
	aus = []


func _stimme_an() -> void:
	stimme.global_position = main.drum_p + Vector3(0, 1.2, 0)
	stimme.play()
	spur = stimme.get_stream_playback()


## Kommt dieser Ton von hier? w, m wie in bandspiel._ton
func meins(w: int, m: int) -> bool:
	return an and (w in [SATZ.RONNY, SATZ.BONGO, SATZ.QUAKI, SATZ.TIKI] or w == SATZ.FRITZ and ((m & 127) <= STUMM or (m & 127) > KLAR))


func _process(_delta: float) -> void:
	if not an:
		if spur:
			_ausklingen()
		return
	if not juke.playing or main.band_pause():
		stille()
		if not juke.playing:
			an = false
		return
	if spur == null:
		return
	var now: int = juke.jetzt()
	var ev: PackedInt32Array = juke.lied.get("ev", PackedInt32Array())
	while idx < ev.size() and ev[idx] <= now + VOR:
		var w := ev[idx + 1]
		var m := ev[idx + 4]
		if now - ev[idx] < 120 and meins(w, m) and not main.funktionen.bandshow.leise(w) and main.bandspiel.nah(main.bandspiel.HOER):
			var ich: int = main.funktionen.bandheld.stimme(w)
			if ich != 2 and (ich == 1 or main.bandspiel.spielt(w)):
				klang_an(w, ev[idx + 2], ev[idx + 3], m, 2.5 if ich == 1 else 0.0, ev[idx] - now)
		idx += SATZ.FELD
	_ausklingen()


## Von Fingern ausgelöst (Üben, freies Spiel, Schlusswirbel): sofort. false = dieser Ton klingt wie immer
func sofort(w: int, n: int, dauer: int, m: int, lauter: float) -> bool:
	if stimme and w == SATZ.RONNY and not an and main.funktionen.bandshow.solo_wer > 0:   # im Bass-Solo dröhnt er in jedem Lied
		if spur == null:
			_stimme_an()
	elif spur == null or not meins(w, m):
		return false
	klang_an(w, n, dauer, m, lauter, 0)
	return true


static func naechster(n: int, liste: Array) -> int:
	return liste.reduce(func(a, b): return a if absi(a - n) <= absi(b - n) else b)


## [Klang, Tonhöhe, dB, einzeln (dämpft den Ton davor)] für diesen Ton. Ohne Knoten, damit man es prüfen kann
static func wahl(w: int, n: int, m: int) -> Array:
	var v := m & 127
	var leiser := clampf(linear_to_db(v / 96.0) * 0.8, -14.0, 2.0)
	match w:
		SATZ.FRITZ:
			if v >= SOLO:
				n = SATZ.in_lage(n, 55, 83)
				var s := naechster(n, TOENE)
				return ["l%d" % s, pow(2.0, (n - s) / 12.0), DB.l, true]
			n = SATZ.in_lage(n, 36, 47)
			var g := naechster(n, GRIFFE)
			var art := "m" if v <= STUMM else "o"
			return [art + str(g), pow(2.0, (n - g) / 12.0), DB[art], true]
		SATZ.RONNY:
			var b := naechster(n, BAESSE)
			return ["b%d" % b, pow(2.0, (n - b) / 12.0), DB.b + leiser, true]
		SATZ.TIKI:   # er hat seine Flöte an den Verstärker gesteckt
			n = SATZ.in_lage(n, 57, 82)
			var t := naechster(n, TOENE)
			return ["l%d" % t, pow(2.0, (n - t) / 12.0), DB.l - FLOETE_LEISER + leiser, true]
		SATZ.QUAKI:
			match n:
				SATZ.BECKEN:
					return ["krach", 1.0, DB.krach + leiser, false]
				SATZ.RASSEL_LANG:
					return ["hutauf", 1.0, DB.hutauf + leiser, false]
			return ["hut", 1.0, DB.hut + leiser, false]
	match n:
		SATZ.CONGA:
			return ["kick", 1.0, DB.kick + leiser, false]
		SATZ.SLAP:
			return ["snare", 1.0, DB.snare + leiser, false]
		SATZ.TIEF:
			return ["tom1", 1.0, DB.tom + leiser, false]
		SATZ.MITTE:
			return ["tom2", 0.8, DB.tom + leiser, false]
		SATZ.HOCH:
			return ["tom2", 1.1, DB.tom + leiser, false]
	return ["hut", 0.62, DB.bell + leiser, false]


## in_ms: so viele ms von jetzt an soll man ihn hören
func klang_an(w: int, n: int, dauer: int, m: int, lauter: float, in_ms: int) -> void:
	var k := wahl(w, n, m)
	var warten: float = in_ms / 1000.0 - AudioServer.get_time_to_next_mix()
	if warten < -0.03:
		zu_spaet += 1
	var nr := spur.play_stream(klang[k[0]], clampf(STILLE - warten * k[1], 0.0, STILLE + 0.1), k[2] + lauter, k[1])
	if nr == AudioStreamPlaybackPolyphonic.INVALID_ID or not k[3]:
		return
	var jetzt := Time.get_ticks_msec()
	if klingt.has(w):
		aus.append([klingt[w][0], jetzt + maxi(0, in_ms), klingt[w][2]])
	klingt[w] = [nr, jetzt + in_ms + maxi(dauer, 70), k[2] + lauter]


func _ausklingen() -> void:
	var jetzt := Time.get_ticks_msec()
	for w in klingt.keys():
		if jetzt > klingt[w][1]:
			aus.append([klingt[w][0], jetzt, klingt[w][2]])
			klingt.erase(w)
	for i in range(aus.size() - 1, -1, -1):
		var rest := 1.0 - (jetzt - int(aus[i][1])) / 50.0
		if rest <= 0.0:
			spur.stop_stream(aus[i][0])
			aus.remove_at(i)
		elif rest < 1.0:
			spur.set_stream_volume(aus[i][0], aus[i][2] + linear_to_db(rest))


func stille() -> void:
	if spur == null:
		return
	for w in klingt:
		aus.append([klingt[w][0], Time.get_ticks_msec(), klingt[w][2]])
	klingt = {}
	_ausklingen()


# ---------------------------------------------------------------- Prüfen

static func selbsttest() -> Array:
	var f := []
	var J = load("res://jukebox.gd")
	var n := 0
	for s in J.SONGS:
		if not s.get("hart", false):
			continue
		n += 1
		var l: Dictionary = SATZ.satz(J.text_notes(s.n, s.bpm))
		if l.ende < 100000 or l.ende > 150000:
			f.append("bandhart: %s dauert %d s" % [s.t, l.ende / 1000])
		var arten := {}
		var tief := 99
		for i in l.ev.size() / 5:
			var w: int = l.ev[i * 5 + 1]
			if w == SATZ.ROSI or w == SATZ.FINE:
				continue
			if w == SATZ.RONNY:
				tief = mini(tief, l.ev[i * 5 + 2])
			var k := wahl(w, l.ev[i * 5 + 2], l.ev[i * 5 + 4])
			arten[k[0].rstrip("0123456789")] = true
			if not ResourceLoader.exists("res://klaenge/hart_%s_0.ogg" % k[0]) or k[1] < 0.6 or k[1] > 1.2:
				f.append("bandhart: %s Ton %s" % [s.t, k])
				break
		if tief > 34 or not arten.has_all(["o", "m", "l", "b", "kick", "snare", "krach"] if s.t != "Regen im Werkzeugkasten" else ["o", "l", "b", "kick"]):
			f.append("bandhart: %s hat nur %s, tiefster Bass %d" % [s.t, arten.keys(), tief])
	if n < 5:
		f.append("bandhart: nur %d harte Lieder" % n)
	return f
