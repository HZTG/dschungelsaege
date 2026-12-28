extends Node
## Update 217: Waldmusik, die wilder wird, je mehr du hackst. Die Aufnahmen backt art/klang/waldmusik.py, je Stimmung fünf Schichten:
## ruhe, trommel, bass, melodie, wild. Sie laufen immer zugleich in EINER Stimme (AudioStreamSynchronized), hier gehen sie nur im Takt auf und zu.
## Es zählen nur die eigenen Schläge. Wer aufhört, hört die Schichten der Reihe nach gehen, bis nur die Ruhe bleibt, dann ist es still.
## Lautstärke: Musik-Regler (Band-Bus). Still bei Band, Radio, Musikanten, Zonen-Lied, Erkennungsmelodie, Film und im Camp.

const SCHICHT := ["ruhe", "trommel", "bass", "melodie", "wild"]
const AB := [0.03, 0.2, 0.4, 0.6, 0.85]    # ab so viel Schwung kommt die Schicht dazu
const VOLL := 50.0           # so viele Sekunden hacken bis ganz wild
const LEER := 26.0           # so lange dauert der Weg zurück
const GEDULD := 6000         # ms ohne Schlag, bis es nachlässt: der Weg zum nächsten Baum zählt noch mit
const LAUT := -5.0
const STUMM := -60.0
## Stimmung -> [Länge eines Takts in Sekunden, Zonen]. Zahlen wie bpm und takt in art/klang/waldmusik.py
const STIMMUNG := {
	"sonnig": [240.0 / 104.0, [1, 5, 6, 8, 13]],
	"moosig": [240.0 / 86.0, [2, 3, 4, 7, 11, 20]],
	"sumpf": [240.0 / 96.0, [10, 15, 19, 26]],
	"glut": [240.0 / 112.0, [9, 12, 16, 17, 25, 27]],
	"glitzer": [240.0 / 78.0, [18, 23, 24]],
	"fest": [180.0 / 144.0, [14, 21, 22, 28]],
}

var main: Node
var pl: AudioStreamPlayer
var schwung := 0.0           # 0 = still, 1 = ganz wild
var schlag_ms := -GEDULD
var will := ""               # Stimmung, die zum letzten Baum passt
var ist := ""                # Stimmung, die gerade läuft
var laedt := ""
var offen := [false, false, false, false, false]
var db := [STUMM, STUMM, STUMM, STUMM, STUMM]
var takt_i := -1
var runde := 0
var headless := DisplayServer.get_name() == "headless"


func _ready() -> void:
	pl = AudioStreamPlayer.new()
	pl.bus = preload("res://jukebox.gd").band_bus()
	add_child(pl)


static func stimmung(z: int) -> String:
	for s in STIMMUNG:
		if z in STIMMUNG[s][1]:
			return s
	return ""


## Zu hören oder gleich zu hören: dann schweigen Klang-Teppich und Zonen-Lied, sonst liefen zwei Tonarten übereinander
func an() -> bool:
	return pl.playing


## Ein eigener Schlag im Holz (hackgefuehl.gd). Es zählt die Zeit, nicht die Zahl: Beil, Spalter und Kettensäge werden gleich schnell wild
func schlag(z: int, gut: bool) -> void:
	var s := stimmung(z)
	if s == "":
		return
	will = s
	var jetzt := Time.get_ticks_msec()
	schwung = minf(1.0, schwung + clampf((jetzt - schlag_ms) / 1000.0, 0.0, 1.2) / VOLL * (1.6 if gut else 1.0))
	schlag_ms = jetzt


## hackton.umgebung, jedes Bild. sperre: hier spielt schon andere Musik, oder es soll still sein
func schritt(delta: float, sperre: bool) -> void:
	if Time.get_ticks_msec() - schlag_ms > GEDULD:
		schwung = maxf(0.0, schwung - delta / LEER)
	if headless or schwung <= 0.0 and not pl.playing:
		return
	var urteil: float = main.KLANGLISTE.db(main, "waldmusik")
	var weg: bool = sperre or not main.cfg.waldmusik or float(main.cfg.musik) <= 0.0 or urteil <= main.KLANGLISTE.STUMM or will != ist
	pl.volume_db = LAUT + maxf(urteil, main.KLANGLISTE.LEISER)
	if not pl.playing:
		if not weg or will != ist:
			_laden()
		if ist != "" and ist == will and not weg and schwung > AB[0]:
			_los()
		return
	var takt: float = STIMMUNG[ist][0]
	var i := int((pl.get_playback_position() + 0.03) / takt) % 16
	if i != takt_i:  # Schichten kommen und gehen nur am Anfang eines Takts
		if i < takt_i:
			runde += 1
		takt_i = i
		offen = schichten(schwung, offen, runde)
	var laut := 0.0
	for k in SCHICHT.size():
		var ziel: float = 0.0 if offen[k] and not weg else STUMM
		# auf: sofort da, zu: über gut zwei Takte leiser. Muss die Musik weichen, dann in einer Sekunde
		var neu := move_toward(db[k], ziel, delta * (400.0 if ziel > db[k] and k > 0 else (60.0 if weg else 14.0 if ziel < db[k] else 25.0)))
		if neu != db[k]:
			db[k] = neu
			(pl.stream as AudioStreamSynchronized).set_sync_stream_volume(k, neu)
		laut = maxf(laut, db_to_linear(neu))
	if laut <= db_to_linear(STUMM + 1.0):
		pl.stop()


## Welche Schichten sind offen? Zurück geht es erst etwas unter der Schwelle, sonst flackert es. Die Melodie macht jede dritte Runde Pause
static func schichten(s: float, war: Array, r: int) -> Array:
	var aus := []
	for k in AB.size():
		aus.append(s > AB[k] - (0.08 if war[k] and k > 0 else 0.0) and not (k == 3 and r % 3 == 2))
	return aus


func _los() -> void:
	db = [-30.0, STUMM, STUMM, STUMM, STUMM]
	offen = [true, false, false, false, false]  # nach einer Pause kommt der Rest erst mit dem nächsten Takt
	for k in SCHICHT.size():
		(pl.stream as AudioStreamSynchronized).set_sync_stream_volume(k, db[k])
	takt_i = 0
	runde = 0
	pl.play()


## Nur die Stimmung, die gerade gebraucht wird, liegt im Speicher (rund 650 KB). Geladen wird im Hintergrund
func _laden() -> void:
	if will == ist or will == "":
		return
	if laedt != will:
		laedt = will
		for k in SCHICHT:
			ResourceLoader.load_threaded_request(pfad(will, k))
	for k in SCHICHT:
		if ResourceLoader.load_threaded_get_status(pfad(laedt, k)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	var _halten := SCHICHT.map(func(k): return ResourceLoader.load_threaded_get(pfad(laedt, k)))  # sonst lädt buendel() noch einmal
	pl.stream = buendel(laedt)
	ist = laedt
	laedt = ""


## Alle fünf Schichten einer Stimmung in einer Stimme, alle offen (so klingt auch die Probe in der Klangliste)
static func buendel(s: String) -> AudioStreamSynchronized:
	var st := AudioStreamSynchronized.new()
	st.stream_count = SCHICHT.size()
	for k in SCHICHT.size():
		var o: AudioStreamOggVorbis = load(pfad(s, SCHICHT[k]))
		o.loop = true
		st.set_sync_stream(k, o)
	return st


static func pfad(s: String, k: String) -> String:
	return "res://klaenge/wm_%s_%s.ogg" % [s, k]


func selbsttest() -> Array:
	var f := []
	for z in range(1, main.ZONES.size()):
		if STIMMUNG.keys().filter(func(s): return z in STIMMUNG[s][1]).size() != 1:
			f.append("waldmusik: Zone %d ohne eigene Stimmung" % z)
	for s: String in STIMMUNG:
		var lang := 0.0
		for k: String in SCHICHT:
			var o: AudioStream = load(pfad(s, k)) if ResourceLoader.exists(pfad(s, k)) else null
			if o == null:
				f.append("waldmusik: %s %s fehlt" % [s, k])
				continue
			if k == "ruhe":
				lang = o.get_length()
			var takte := o.get_length() / float(STIMMUNG[s][0])  # 16 Takte, die Trommel 8: nur so bleiben sie zusammen
			if absf(takte - (8.0 if k == "trommel" else 16.0)) > 0.001:
				f.append("waldmusik: %s %s hat %.3f Takte" % [s, k, takte])
	var nix := [false, false, false, false, false]
	if schichten(0.0, nix, 0) != nix or schichten(0.3, nix, 0) != [true, true, false, false, false] or schichten(1.0, nix, 0) != [true, true, true, true, true] or schichten(1.0, nix, 2)[3] or not schichten(0.35, [true, true, true, false, false], 0)[2]:
		f.append("waldmusik: Schichten")
	var alt := [schwung, schlag_ms, will]
	schwung = 0.0
	schlag(1, false)
	if schwung <= 0.0 or schwung > 0.05 or will != "sonnig":
		f.append("waldmusik: Schwung %f %s" % [schwung, will])
	schlag_ms -= GEDULD * 2
	schritt(LEER * 2.0, false)
	if schwung != 0.0:
		f.append("waldmusik: klingt nicht aus")
	schwung = alt[0]
	schlag_ms = alt[1]
	will = alt[2]
	return f
