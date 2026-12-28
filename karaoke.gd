extends "res://spassort.gd"
## Update 169 Karaoke am Feuer (Adrians Lieblingsplatz, die Band bleibt, wie sie ist): Auf dem Podest neben der Bühne steht ein Mikrofon.
## - Vier eigene Lieder mit eigenem Text (LIEDER). Die ganze Band spielt (bandsatz.gd macht die Begleitung), Rosi singt vor.
## - Der Text läuft unten mit, ein Glühwürmchen hüpft von Silbe zu Silbe. [E] oder Linksklick bei jeder Silbe, lange Silben hält man fest.
##   Jeder Treffer singt wirklich: die eigene Stimme klingt eine Oktave unter Rosi, alle hören sie. Daneben klingt schief.
## - Bis zu vier Leute: die Strophen gehen reihum, den Refrain singen alle. Allein singt man alles, der Affen-Chor hilft beim Refrain.
## - Drei Frösche vom Teich hüpfen auf ihre Baumstümpfe und halten am Ende Kellen mit Punkten hoch.
## Der Host zählt die Zeilen. Daten: main.prog.karaoke {Lied-Nummer: [Punkte, Namen]}

const PLATZ := AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 1.7, 1.6))
const RINGE := [16.0]
const ORT := Vector3(3.33, 0, -1.61)        # vom Feuer aus, gegenüber vom Mitspiel-Platz der Band (lagerplan.gd)
const WEIT := 17.0
const VORLAUF := 8                          # Schläge, bevor der Text beginnt
const TREFF := 190                          # ms, so weit daneben zählt noch
const GENAU := 80
const LANG := 1.4                           # ab so vielen Schlägen hält man die Silbe
const PREIS_MAX := 3
const JURY := [Vector3(-4.2, 0, -1.7), Vector3(-4.45, 0, -0.8), Vector3(-4.35, 0, 0.15)]
const JURY_NAME := ["Kröti", "Blubb", "Opa Unke"]
const CHOR := [[Vector3(2.75, 0.07, -2.85), "affe", "Hut_saeger"], [Vector3(4.1, 0.07, -3.0), "affe", "Hut_pflanzer"]]
const LOB := [["Mein Teich hat Wellen bekommen!", "So schön quakt keiner!", "Zugabe! Zugabe!"], ["Das war fein.", "Mir hat es gefallen.", "Ich habe mitgewippt."],
	["Mutig! Sehr mutig.", "Der Wille war da.", "Nochmal, dann wird es toll."]]
## Text: Leerzeichen trennt Wörter, | trennt Silben. Jede Zeile hat acht Schläge, jede Silbe einen Ton. true = Refrain, den singen alle
const LIEDER := [
	{"t": "Hau ruck, kleiner Baum", "wie": "Fröhlich und leicht. Gut zum Anfangen.", "bild": "lied_10", "bpm": 116, "z": [
		["Mor|gens früh, da geh ich raus,", "E4 E4 G4 G4 A4 G4 E4-2", false],
		["mei|ne Axt kommt mit zum Baum.", "F4 F4 A4 A4 G4 F4 D4-2", false],
		["O|pa ruft noch aus dem Haus:", "E4 E4 G4 G4 A4 G4 C5-2", false],
		["Früh|stück gibt's sonst nur im Traum!", "B4 A4 G4 F4 E4 D4 C4-2", false],
		["Hau ruck, hau ruck, kip|pe um!", "C5 A4 B4 G4 A4 G4 E4-2", true],
		["Und der gan|ze Wald macht: Bumm!", "F4 F4 A4 A4 G4 F4 D4-2", true],
		["Hau ruck, hau ruck, eins, zwei, drei,", "C5 A4 B4 G4 A4 C5 B4-2", true],
		["und der Af|fe klatscht da|bei!", "C5 B4 A4 G4 A4 B4 C5-2", true],
		["A|bends brennt das Feu|er klein,", "E4 E4 G4 G4 A4 G4 E4-2", false],
		["al|le sum|men leis mit ein.", "F4 F4 A4 A4 G4 F4 D4-2", false],
		["Mor|gen muss ich wie|der raus,", "E4 E4 G4 G4 A4 G4 C5-2", false],
		["doch mein Bett, das lacht mich aus.", "B4 A4 G4 F4 E4 D4 C4-2", false],
		["Hau ruck, hau ruck, kip|pe um!", "C5 A4 B4 G4 A4 G4 E4-2", true],
		["Und der gan|ze Wald macht: Bumm!", "F4 F4 A4 A4 G4 F4 D4-2", true],
		["Hau ruck, hau ruck, eins, zwei, drei,", "C5 A4 B4 G4 A4 C5 B4-2", true],
		["und der Af|fe klatscht da|bei!", "C5 B4 A4 G4 A4 B4 C5-2", true]]},
	{"t": "Der Affe hat mein Brot", "wie": "Eine wahre Geschichte. Ein bisschen schneller.", "bild": "lied_11", "bpm": 112, "z": [
		["Der Af|fe hat mein Brot ge|klaut,", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 G4-0.5 A4-2 R-1", false],
		["das war mit Kä|se und mit Kraut.", "E4-0.5 A4 A4-0.5 C5 D5 C5-0.5 B4-0.5 E4-2 R-1", false],
		["Er sitzt da o|ben auf dem Dach", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 G4-0.5 A4-2 R-1", false],
		["und macht beim Kau|en rich|tig Krach.", "D4-0.5 F4 F4-0.5 A4 G4 E4-0.5 G4-0.5 A4-2 R-1", false],
		["Schmatz, schmatz, schmatz! Das war mein Schatz!", "C5 C5 C5-1.5 B4-0.5 A4 G4 A4-2", true],
		["Schmatz, schmatz, schmatz! Du fre|cher Spatz!", "D5 D5 D5-1.5 C5-0.5 B4 A4 B4-2", true],
		["Komm run|ter hier und teil mit mir,", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 B4-0.5 C5-2 R-1", true],
		["dann ba|cke ich noch eins mit dir.", "E5-0.5 D5 C5-0.5 B4 A4 G4-0.5 G#4-0.5 A4-2 R-1", true],
		["Jetzt sitzt er ne|ben mir am Tisch,", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 G4-0.5 A4-2 R-1", false],
		["er riecht nach Ho|nig und nach Fisch.", "E4-0.5 A4 A4-0.5 C5 D5 C5-0.5 B4-0.5 E4-2 R-1", false],
		["Wir tei|len Brot, wir tei|len Brei,", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 G4-0.5 A4-2 R-1", false],
		["und mor|gen kom|men noch mal zwei.", "D4-0.5 F4 F4-0.5 A4 G4 E4-0.5 G4-0.5 A4-2 R-1", false],
		["Schmatz, schmatz, schmatz! Das war mein Schatz!", "C5 C5 C5-1.5 B4-0.5 A4 G4 A4-2", true],
		["Schmatz, schmatz, schmatz! Du fre|cher Spatz!", "D5 D5 D5-1.5 C5-0.5 B4 A4 B4-2", true],
		["Komm run|ter hier und teil mit mir,", "E4-0.5 A4 A4-0.5 C5 B4 A4-0.5 B4-0.5 C5-2 R-1", true],
		["dann ba|cke ich noch eins mit dir.", "E5-0.5 D5 C5-0.5 B4 A4 G4-0.5 G#4-0.5 A4-2 R-1", true]]},
	{"t": "Gute Nacht, alter Baum", "wie": "Ruhig und warm. Schön, wenn das Feuer knistert.", "bild": "lied_12", "bpm": 88, "z": [
		["Gu|te Nacht, du al|ter Baum,", "E4 G4 C5-1.5 B4-0.5 A4 G4 A4-2", false],
		["träum den al|ler|grün|sten Traum.", "F4 A4 C5-1.5 A4-0.5 G4 E4 G4-2", false],
		["Schläft der Specht, dann schläfst auch du,", "E4 G4 C5-1.5 D5-0.5 E5 D5 C5-2", false],
		["und der Mond, der deckt dich zu.", "A4 B4 C5-1.5 A4-0.5 G4 B4 C5-2", false],
		["Lei|se, lei|se weht der Wind,", "C5 C5 D5-1.5 D5-0.5 E5 D5 C5-2", true],
		["bis die Ster|ne bei uns sind.", "A4 A4 B4-1.5 B4-0.5 C5 A4 G4-2", true],
		["Mor|gen weckt dich Son|nen|schein,", "E4 G4 C5-1.5 D5-0.5 E5 D5 C5-2", true],
		["und du wirst noch grö|ßer sein.", "A4 B4 C5-1.5 A4-0.5 G4 B4 C5-2", true],
		["Gu|te Nacht, ihr Frö|sche dort,", "E4 G4 C5-1.5 B4-0.5 A4 G4 A4-2", false],
		["quakt heut nicht mehr im|mer|fort.", "F4 A4 C5-1.5 A4-0.5 G4 E4 G4-2", false],
		["Fritz legt die Gi|tar|re hin,", "E4 G4 C5-1.5 D5-0.5 E5 D5 C5-2", false],
		["weil ich auch schon mü|de bin.", "A4 B4 C5-1.5 A4-0.5 G4 B4 C5-2", false],
		["Lei|se, lei|se weht der Wind,", "C5 C5 D5-1.5 D5-0.5 E5 D5 C5-2", true],
		["bis die Ster|ne bei uns sind.", "A4 A4 B4-1.5 B4-0.5 C5 A4 G4-2", true],
		["Mor|gen weckt dich Son|nen|schein,", "E4 G4 C5-1.5 D5-0.5 E5 D5 C5-2", true],
		["und du wirst noch grö|ßer sein.", "A4 B4 C5-1.5 A4-0.5 G4 B4 C5-2", true]]},
	{"t": "Quak-Rock", "wie": "Laut und wild. Das Lieblingslied der Frösche.", "bild": "lied_13", "bpm": 126, "z": [
		["Quak, quak, quak, quak! Der Teich macht Krach!", "G4 E4 G4 E4 G4-0.5 A4-0.5 B4 C5-2", true],
		["Quak, quak, quak, quak! Wir blei|ben wach!", "G4 E4 G4 E4 F4-0.5 E4-0.5 D4 G4-2", true],
		["Die Grü|nen ge|ben heut den Ton,", "C5-0.5 C5-0.5 B4-0.5 B4-0.5 A4-0.5 A4-0.5 G4 E4-2 R-2", false],
		["und O|pa schnarcht im Takt da|von.", "F4-0.5 F4-0.5 A4-0.5 A4-0.5 G4-0.5 G4-0.5 E4 D4-2 R-2", false],
		["Die Kat|ze spielt auf ei|nem Topf,", "C5-0.5 C5-0.5 B4-0.5 B4-0.5 A4-0.5 A4-0.5 G4 E4-2 R-2", false],
		["der Wasch|bär wäscht sich schnell den Kopf.", "F4-0.5 F4-0.5 A4-0.5 A4-0.5 G4-0.5 A4-0.5 B4 C5-2 R-2", false],
		["Quak, quak, quak, quak! Der Teich macht Krach!", "G4 E4 G4 E4 G4-0.5 A4-0.5 B4 C5-2", true],
		["Quak, quak, quak, quak! Wir blei|ben wach!", "G4 E4 G4 E4 F4-0.5 E4-0.5 D4 G4-2", true],
		["Und wer nicht tan|zen kann, der springt,", "C5-0.5 C5-0.5 B4-0.5 B4-0.5 A4-0.5 A4-0.5 G4 E4-2 R-2", false],
		["bis auch der letz|te Kä|fer singt.", "F4-0.5 F4-0.5 A4-0.5 A4-0.5 G4-0.5 A4-0.5 B4 C5-2 R-2", false],
		["Quak, quak, quak, quak! Der Teich macht Krach!", "G4 E4 G4 E4 G4-0.5 A4-0.5 B4 C5-2", true],
		["Quak, quak, quak, quak! Wir blei|ben wach!", "G4 E4 G4 E4 F4-0.5 E4-0.5 D4 G4-2", true]]},
]
const GOLD := Color(1.0, 0.84, 0.35)
const CREME := Color(1.0, 0.95, 0.84)

var phase := ""                 # "", "singt", "noten"
var lied_i := 0
var saenger: Array = []         # Spieler-Nummern
var toene: Array = []           # [ms, Dauer, Note, Zeile]
var zeilen: Array = []          # {von, bis (Ton-Nummern), silben, alle, ab, zu (ms)}
var gut: Array = []             # je Ton: -1 offen, sonst 0..1
var haelt := -1                 # Ton, den ich gerade halte
var gemeldet := 0               # so viele Zeilen habe ich gemeldet
var wort := ""                  # "Super!" und Co.
var wort_t := 0.0
var stimm_ms := {}              # Spieler -> ms des letzten Tons
var stimmen: Array = []
var stimm_n := 0
# Host
var punkte: Array = []
var uhr := 0.0
var sek := 0.0
# Bild
var froesche: Array = []        # {n (Frosch), stumpf, kelle, zahl, t}
var chor: Array = []
var noten: Array = []
var noten_t := 0.0
var mikros := {}
var birnen: OmniLight3D


func _init() -> void:
	_init_ort(0)


func _ready() -> void:
	process_priority = 6        # nach den Spielern und dem Duell: Arm mit Mikrofon


func feuer() -> Vector3:
	return main._flat(main.FIRE_POS)


# ---------------------------------------------------------------- Lied bauen

static func silben(text: String) -> Array:
	var out := []
	for w in text.split(" ", false):
		var t: PackedStringArray = w.split("|")
		for i in t.size():
			out.append(t[i] + (" " if i == t.size() - 1 else ""))
	return out


## Noten für die Band. Gesungenes trägt das Instrument "Chor", dann singt Rosi es
func als_lied(i: int) -> PackedInt32Array:
	var l: Dictionary = LIEDER[i]
	var alles := "R-%d" % VORLAUF
	for z in l.z:
		alles += " " + z[1]
	var d: PackedInt32Array = main.juke.text_notes(alles + " R-4", l.bpm)
	for k in range(0, d.size(), 3):
		if d[k] & main.juke.SATZ.META == 0:
			d[k] = main.juke.SATZ.wort(d[k], 1, 53, 100)
	return d


func _laden(i: int) -> void:
	lied_i = i
	toene = []
	zeilen = []
	gut = []
	var l: Dictionary = LIEDER[i]
	var schlag := 60000.0 / float(l.bpm)
	var ms := []
	var d := als_lied(i)
	for k in range(0, d.size(), 3):
		if d[k] & main.juke.SATZ.META == 0:
			ms.append([d[k + 1], roundi(d[k + 2] / 0.9), d[k] & 127])
	var n := 0
	for z in l.z.size():
		var si := silben(tr(l.z[z][0]))
		var anz := 0
		for t in str(l.z[z][1]).split(" "):
			anz += int(not t.begins_with("R"))
		zeilen.append({"von": n, "bis": n + anz - 1, "silben": si, "alle": l.z[z][2], "ab": int((VORLAUF + z * 8) * schlag), "zu": int((VORLAUF + z * 8 + 8) * schlag)})
		for k in anz:
			toene.append(ms[n + k] + [z])
			gut.append(-1.0)
		n += anz


## Wer singt Zeile z? 0 = alle
func dran(z: int) -> int:
	if saenger.is_empty() or zeilen[z].alle or saenger.size() == 1:
		return 0 if saenger.size() != 1 else int(saenger[0])
	var nr_ := 0
	for k in z:
		nr_ += int(not zeilen[k].alle)
	return int(saenger[nr_ % saenger.size()])


func meine(z: int) -> bool:
	var d := dran(z)
	return ich_id() in saenger and (d == 0 or d == ich_id())


func jetzt() -> int:
	return main.juke.jetzt()


func zeile_jetzt(t: int) -> int:
	for z in zeilen.size():
		if t < int(zeilen[z].zu) - 60:
			return z
	return zeilen.size() - 1


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i >= LIEDER.size() or not offen() or not spieler_nah(s, 9.0):
		return
	if phase != "":
		if phase == "singt" and i == lied_i:
			_dazu(s)
		return
	if fk.bandtour.unterwegs():
		main._tell(s, "Die Band ist gerade auf Tour. Sie kommt bald zurück.")
		return
	if fk.konzert.phase != "":
		main._tell(s, "Gerade ist Konzert. Danach gehört das Mikrofon wieder dir.")
		return
	if main.band_pause():
		main._tell(s, "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder.")
		return
	if fk.bandheld.mitten_drin() != "":
		main._tell(s, fk.bandheld.mitten_drin())
		return
	punkte = []
	uhr = 0.0
	main.play_song_z.rpc(LIEDER[i].t, main.juke.SATZ.packen(als_lied(i)), main._pname(s), 0)
	stand.rpc("singt", i, [s], [])


@rpc("any_peer", "call_local", "reliable")
func req_mit() -> void:
	if multiplayer.is_server() and phase == "singt":
		_dazu(main._sender())


func _dazu(s: int) -> void:
	if s in saenger or saenger.size() >= 4 or not spieler_nah(s, WEIT):
		return
	stand.rpc("mit", lied_i, saenger + [s], [])


## Eine Zeile ist gesungen: q = 0 bis 100
@rpc("any_peer", "call_local", "reliable")
func req_zeile(q: int) -> void:
	if multiplayer.is_server() and phase == "singt" and main._sender() in saenger and punkte.size() < 100:
		punkte.append(clampi(q, 0, 100))


func schnitt() -> float:
	return punkte.reduce(func(a, b): return a + b, 0.0) / maxf(1.0, punkte.size())


## Kröti ist streng, Blubb freut sich über alles, Opa Unke hört nicht mehr so gut
static func noten_fuer(q: float, zufall: float) -> Array:
	return [clampi(floori(q / 10.0), 1, 10), clampi(ceili(q / 10.0) + 1, 5, 10), clampi(roundi(q / 10.0 + zufall), 2, 10)]


func _host(delta: float) -> void:
	uhr += delta
	sek += delta
	if phase == "noten":
		if uhr > 9.0:
			stand.rpc("", lied_i, [], [])
		return
	if sek < 0.5:
		return
	sek = 0.0
	if uhr > 3.0 and main.juke.title != str(LIEDER[lied_i].t):  # jemand hat ein anderes Lied gewünscht oder die Band angehalten
		stand.rpc("", lied_i, [], [])
		return
	var da := saenger.filter(func(p): return main._player(p) != null and main._player(p).global_position.distance_to(feuer()) < WEIT + 3.0)
	if da.size() != saenger.size():
		stand.rpc("mit" if not da.is_empty() else "", lied_i, da, [])
		return
	fk.campmusik.kombo[-7] = [int(8.0 + schnitt() / 8.0), Time.get_ticks_msec()]  # die Leute vom Weg tanzen mit, je besser desto mehr
	if jetzt() > int(zeilen[-1].zu) + 500:
		_urteil()


func _urteil() -> void:
	var q := schnitt()
	var nt := noten_fuer(q, randf_range(-1.5, 1.5))
	var summe: int = nt[0] + nt[1] + nt[2]
	var namen := " und ".join(saenger.map(func(p): return main._pname(p)))
	var d: Dictionary = main.prog.get("karaoke", {}).duplicate()
	var alt: Array = d.get(str(lied_i), [0, ""])
	var rekord := summe > int(alt[0])
	if rekord:
		d[str(lied_i)] = [summe, namen]
		main.prog["karaoke"] = d
	for p in saenger:
		fk.buff(p, "ohrwurm", 240.0)
		fk.erfahrung.geben(p, "lied")
		if fk.heute_frei(p, "karaoke", PREIS_MAX):
			fk.heute_plus(p, "karaoke")
			var g: float = fk.preis(1.0 + summe / 10.0)
			main.money += g
			main._give(p, "banane", 1)
			main._tell(p, "Die Leute werfen Münzen und eine Banane: %s." % main.fmt(g))
	uhr = 0.0
	stand.rpc("noten", lied_i, saenger, nt)
	main._send_team(0, "%s: %d von 30 Punkten für %s." % [LIEDER[lied_i].t, summe, namen] + (" Neuer Rekord!" if rekord else ""))


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if phase == "singt":
		stand.rpc_id(id, phase, lied_i, saenger, [])



@rpc("authority", "call_local", "reliable")
func stand(ph: String, i: int, wer: Array, nt: Array) -> void:
	if i < 0 or i >= LIEDER.size():
		return
	saenger = wer
	if ph == "mit":             # jemand kam dazu oder ging: die Zeilen werden neu verteilt
		if phase == "singt":
			gemeldet = maxi(gemeldet, zeile_jetzt(jetzt()))
		return
	if ph == "singt":
		_laden(i)
		gemeldet = 0
		haelt = -1
		wort_t = 0.0
	phase = ph
	noten = nt
	noten_t = 0.0
	if ph == "":
		saenger = []
		schau_zeigen(false)
	if headless:
		return
	main.overlay_auffrischen()
	if ph == "singt":
		if ich_id() in wer and main.overlay_kind == "fk_" + str(name):
			main.open_overlay("")
		main.play_sfx("applaus", node.global_position + Vector3(0, 1, 0), -4.0)


func taste() -> String:
	return "Singen" if phase == "singt" and ich_id() in saenger else ""


func druck(an: bool) -> void:
	var t := jetzt()
	if not an:
		_loslassen(t)
		return
	_loslassen(t)
	var best := -1
	var bd := TREFF + 1
	for i in toene.size():
		var d := absi(int(toene[i][0]) - t)
		if d < bd and float(gut[i]) < 0.0 and meine(toene[i][3]):
			bd = d
			best = i
	if best < 0:
		var z := zeile_jetzt(t)
		if t > int(zeilen[z].ab) and meine(z):  # daneben: ein schiefer Ton
			stimme.rpc(int(toene[mini(int(zeilen[z].von), toene.size() - 1)][2]) + 1, 160)
			_wort("Schief!")
		return
	var lang := int(toene[best][1]) >= LANG * 60000.0 / float(LIEDER[lied_i].bpm)
	gut[best] = (1.0 if bd <= GENAU else 0.75) * (0.55 if lang else 1.0)
	haelt = best if lang else -1
	stimme.rpc(int(toene[best][2]) - 12, int(toene[best][1]))
	_wort("Genau!" if bd <= GENAU else "Schön!")


func _loslassen(t: int) -> void:
	if haelt < 0:
		return
	var e: Array = toene[haelt]
	var teil := clampf((t - int(e[0])) / (float(e[1]) * 0.75), 0.0, 1.0)
	gut[haelt] = float(gut[haelt]) / 0.55 * (0.55 + 0.45 * teil)
	if teil < 0.95:
		still.rpc()
	haelt = -1


func _wort(t: String) -> void:
	wort = t
	wort_t = 0.6


## So singt jemand gerade: Ton aus seinem Mund, alle hören es
@rpc("any_peer", "call_local", "reliable")
func stimme(note: int, dauer: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if phase != "singt" or not s in saenger or p == null:
		return
	stimm_ms[s] = Time.get_ticks_msec()
	if headless or main.local_player == null or p.global_position.distance_to(main.local_player.global_position) > 60.0:
		return
	if stimmen.is_empty():
		for k in 8:
			var a := AudioStreamPlayer3D.new()
			a.unit_size = 9.0
			a.max_distance = 70.0
			a.max_db = 0.0
			a.bus = main.juke.band_bus()
			main.add_child(a)
			stimmen.append(a)
	var k: Array = main.juke.klang(main.juke.STIMME + clampi(note, 45, 88))
	stimm_n = (stimm_n + 1) % stimmen.size()
	var pl: AudioStreamPlayer3D = stimmen[stimm_n]
	pl.set_meta("wer", s)
	pl.global_position = p.global_position + Vector3(0, 1.6, 0)
	main.juke.halte(pl, k[0], k[1], -4.0, clampi(dauer, 100, 3000), 80)


@rpc("any_peer", "call_local", "reliable")
func still() -> void:
	var s: int = main._sender()
	for a in stimmen:
		if a.playing and int(a.get_meta("wer", 0)) == s:
			main.juke.dampfe(a)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "Karaoke"
	main.add_child(node)
	fk.teil(node, GLB, "MikroPodest", Vector3.ZERO)
	fk.teil(node, "band2", "Mikro", Vector3(0, 0.17, -0.42))
	fk.verstecken(self)


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty() or main.juke == null:
		return
	ort_da()
	if node.visible and birnen == null and not headless:
		_licht()
	if phase == "":
		if not froesche.is_empty():
			_froesche_weg(delta)
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	wort_t = maxf(0.0, wort_t - delta)
	noten_t += delta
	var nah: bool = main.local_player.global_position.distance_to(feuer()) < 45.0
	var hoert: bool = phase == "singt" and main.local_player.global_position.distance_to(feuer()) < 26.0
	schau_zeigen(hoert, 960.0, 214.0)
	if phase == "singt" and ich_id() in saenger:
		_ich_tick()
	_mikros()
	if nah:
		_bild(delta)


func _licht() -> void:
	birnen = OmniLight3D.new()
	birnen.light_color = Color(1, 0.82, 0.5)
	birnen.omni_range = 3.5
	birnen.light_energy = 0.0
	birnen.position = Vector3(0, 1.2, 0)
	node.add_child(birnen)


## Zeilen melden, sobald sie vorbei sind
func _ich_tick() -> void:
	var t := jetzt()
	if haelt >= 0 and t > int(toene[haelt][0]) + int(toene[haelt][1]):
		_loslassen(t)
	while gemeldet < zeilen.size() and t > int(toene[int(zeilen[gemeldet].bis)][0]) + int(toene[int(zeilen[gemeldet].bis)][1]) + TREFF:
		if meine(gemeldet):
			req_zeile.rpc_id(1, zeile_punkte(gemeldet))
		gemeldet += 1


func zeile_punkte(z: int) -> int:
	var s := 0.0
	for i in range(int(zeilen[z].von), int(zeilen[z].bis) + 1):
		s += maxf(0.0, float(gut[i]))
	return roundi(100.0 * s / (int(zeilen[z].bis) - int(zeilen[z].von) + 1))


## Wer singt, hält ein Mikrofon vor den Mund und wiegt sich
func _mikros() -> void:
	for p in mikros.keys():
		if phase != "singt" or not p in saenger or not is_instance_valid(mikros[p]):
			if is_instance_valid(mikros[p]):
				mikros[p].queue_free()
			mikros.erase(p)
	if phase != "singt":
		return
	for s in saenger:
		var p = main._player(s)
		if p == null:
			continue
		if not mikros.has(s):
			mikros[s] = fk.teil(p.model, "band2", "Mikro", Vector3(0.1, 1.02, -0.42) + p.vorn * 0.5, 0.0, 0.32)
			mikros[s].rotation.x = 0.5
		p.arm_r.rotation = Vector3(1.75, 0, -0.35)
		var seit := (Time.get_ticks_msec() - int(stimm_ms.get(s, -9999))) / 1000.0
		p.arm_l.rotation = Vector3(0.3 + 1.6 * exp(-seit * 2.5), 0, -0.5 * exp(-seit * 2.5))
		if p.head:
			p.head.rotation.x = 0.25 * exp(-seit * 3.0)


func _bild(delta: float) -> void:
	var puls: float = main.juke.puls()
	if birnen:
		birnen.light_energy = 0.9 + 0.7 * exp(-fposmod(puls, 1.0) * 3.0)
	if froesche.is_empty():
		_froesche_bauen()
	for k in froesche.size():
		_frosch(k, delta, puls)
	var refrain: bool = phase == "singt" and bool(zeilen[zeile_jetzt(jetzt())].alle)
	if chor.is_empty() and phase == "singt":
		for c in CHOR:
			var o: Vector3 = feuer() + c[0]
			var f := FIG.bauen(main, main, c[1], o, atan2(o.x - feuer().x, o.z - feuer().z), 0, c[2])
			f.n.set_meta("darf_rein", true)
			f.n.scale = Vector3.ONE * 0.8
			chor.append(f)
	for k in chor.size():  # der Affen-Chor wippt, beim Refrain gehen die Arme hoch
		var f: Dictionary = chor[k]
		var s := sin(puls * PI)
		f.k.position.y = absf(s) * (0.16 if refrain else 0.03)
		f.k.rotation.z = s * (0.14 if refrain else 0.06)
		var ziel := 2.5 + s * 0.3 if refrain or phase == "noten" else 0.3
		f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, ziel, minf(1.0, delta * 8.0))
		f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, ziel, minf(1.0, delta * 8.0))
		f.kopf.rotation.x = 0.3 * absf(s) if refrain else 0.0


func _froesche_bauen() -> void:
	for k in 3:
		var o: Vector3 = feuer() + JURY[k]
		var d: Dictionary = {"t": -0.35 * k, "weg": -1.0}
		d["stumpf"] = fk.teil(main, "platz", "Stumpf", o, k * 1.3, 0.42)
		d["n"] = Node3D.new()
		main.add_child(d.n)
		var fr: Node3D = fk.teil(d.n, "tiere", "Frosch", Vector3.ZERO, 0.0, 2.7 + 0.3 * (k % 2))
		d["fr"] = fr
		d["gr"] = fr.scale.x
		d.n.position = o + Vector3(-2.0, 0, -9.0)
		d["kelle"] = fk.teil(d.n, GLB, "NotenKelle", Vector3(0.38, -0.1, -0.05))
		d["zahl"] = fk.schild(d.kelle, "", Vector3(0, 0.72, -0.045), 84, Color(0.3, 0.14, 0.05))
		d.kelle.visible = false
		for m in [d.stumpf, d.n]:
			m.set_meta("darf_rein", true)
		froesche.append(d)


func _frosch(k: int, delta: float, puls: float) -> void:
	var d: Dictionary = froesche[k]
	var n: Node3D = d.n
	var o: Vector3 = feuer() + JURY[k] + Vector3(0, 0.31, 0)
	d.t = float(d.t) + delta
	var u := clampf(float(d.t) / 2.6, 0.0, 1.0)
	if u < 1.0:  # in fünf Sprüngen vom Teich herüber
		var von := o + Vector3(-2.0, -0.31, -9.0)
		var h := u * 5.0
		n.position = von.lerp(o, u) + Vector3(0, sin(fposmod(h, 1.0) * PI) * 0.75, 0)
		n.rotation.y = atan2(von.x - o.x, von.z - o.z)
		return
	n.position = o
	var blick: Vector3 = o - feuer() - ORT
	n.rotation.y = lerp_angle(n.rotation.y, atan2(blick.x, blick.z), minf(1.0, delta * 6.0))
	var s := exp(-fposmod(puls + k * 0.5, 1.0) * 5.0)
	var g: float = d.gr
	(d.fr as Node3D).scale = Vector3(g * (1.0 + 0.1 * s), g * (1.0 - 0.12 * s), g * (1.0 + 0.1 * s))
	if phase != "noten" or noten.size() < 3:
		return
	var hoch := clampf((noten_t - 0.7 - k * 1.6) / 0.28, 0.0, 1.0)
	if hoch > 0.0 and not d.kelle.visible:
		d.kelle.visible = true
		d.zahl.text = str(int(noten[k]))
		fk.campmusik.klinge(fk.campmusik.FROSCH, 52 + int(noten[k]) * 2, n.position, 0.0, 420)
		sagt(d, 1.75, tr(JURY_NAME[k]) + ": " + tr(LOB[0 if int(noten[k]) >= 8 else (1 if int(noten[k]) >= 5 else 2)][k]), 1.55 if k < 2 else 3.0)
		if k == 2:
			var summe: int = int(noten[0]) + int(noten[1]) + int(noten[2])
			main.play_sfx("fanfare" if summe >= 22 else "applaus", node.global_position, -2.0)
			for q in (3 if summe >= 22 else 1):
				main.confetti_at(node.global_position + Vector3(randf_range(-1.5, 1.5), 2.6, randf_range(-1.5, 1.5)))
	(d.kelle as Node3D).position.y = lerpf(-0.5, 0.1, ease(hoch, 0.3))
	(d.kelle as Node3D).rotation.z = sin(noten_t * 3.0 + k) * 0.08


## Vorbei: die Frösche springen wieder davon
func _froesche_weg(delta: float) -> void:
	if not chor.is_empty():
		weg(chor)
	if birnen:
		birnen.light_energy = 0.0
	_mikros()
	for k in froesche.size():
		var d: Dictionary = froesche[k]
		d.weg = maxf(0.0, float(d.weg)) + delta
		d.kelle.visible = false
		var u := clampf((float(d.weg) - 0.3 * k) / 2.2, 0.0, 1.0)
		var o: Vector3 = feuer() + JURY[k] + Vector3(0, 0.31, 0)
		(d.n as Node3D).position = o.lerp(o + Vector3(-2.0, -0.31, -9.0), u) + Vector3(0, sin(fposmod(u * 5.0, 1.0) * PI) * 0.7, 0)
		(d.n as Node3D).rotation.y = 0.2
	if float(froesche[2].weg) > 3.0 or headless:
		for d in froesche:
			main.chips(d.stumpf.position + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.3), 6)
			d.stumpf.queue_free()
			d.n.queue_free()
		froesche.clear()


# ---------------------------------------------------------------- Der Text läuft mit

func malen(c: Control, g: Vector2) -> void:
	if phase != "singt" or zeilen.is_empty():
		return
	var t := jetzt()
	var z := zeile_jetzt(t)
	var ze: Dictionary = zeilen[z]
	brett(c, Rect2(Vector2.ZERO, g))
	var d := dran(z)
	var ich: bool = ich_id() in saenger
	var wer := "" if not ich else (tr("Alle zusammen") if d == 0 else (tr("Du bist dran") if d == ich_id() else str(main._pname(d))))
	schrift(c, wer if ich else "♪ " + tr(LIEDER[lied_i].t), Vector2(20, 30), 21, GOLD if meine(z) else Color(0.62, 0.8, 1.0))
	if ich and wort_t > 0.0:
		schrift(c, tr(wort), Vector2(g.x * 0.5 - 100, 32), 25, Color(1, 0.55, 0.42, minf(1.0, wort_t * 3.0)) if wort == "Schief!" else Color(0.65, 1.0, 0.55, minf(1.0, wort_t * 3.0)), 200, HORIZONTAL_ALIGNMENT_CENTER)
	_bahn(c, Rect2(20, 42, g.x - 40, 72), t)
	var anfang := int(zeilen[0].ab)
	if t < anfang - 200:
		var rest := ceili((anfang - t) / (60000.0 / float(LIEDER[lied_i].bpm)))
		if ich:
			schrift(c, tr("Tipp bei jeder Silbe auf den Knopf. Lange Balken hältst du fest.") if main.mobile else tr("Drück [E] oder Linksklick bei jeder Silbe. Lange Balken hältst du fest."), Vector2(20, 150), 20, CREME, g.x - 40, HORIZONTAL_ALIGNMENT_CENTER)
		if rest <= 4:
			schrift(c, str(rest), Vector2(0, 200), 44, GOLD, g.x, HORIZONTAL_ALIGNMENT_CENTER)
			return
	_zeile(c, z, Vector2(g.x * 0.5, 160), 34, t, g.x - 60)
	if z + 1 < zeilen.size():
		_zeile(c, z + 1, Vector2(g.x * 0.5, 197), 21, -1, g.x - 60)


## Balken nach Tonhöhe, sie laufen auf die goldene Linie zu
func _bahn(c: Control, r: Rect2, t: int) -> void:
	c.draw_rect(r, Color(0, 0, 0, 0.28))
	var x0 := r.position.x + 90.0
	var px := (r.size.x - 90.0) / 2900.0
	for i in toene.size():
		var e: Array = toene[i]
		var a := x0 + (int(e[0]) - t) * px
		var b := x0 + (int(e[0]) + int(e[1]) * 0.86 - t) * px
		if b < r.position.x or a > r.end.x:
			continue
		a = maxf(a, r.position.x)
		b = minf(b, r.end.x)
		var y := r.end.y - 12.0 - (int(e[2]) - 60) / 16.0 * (r.size.y - 24.0)
		var f := (Color(1.0, 0.62, 0.3) if dran(e[3]) == 0 else GOLD) if meine(e[3]) else Color(0.5, 0.62, 0.75)
		if meine(e[3]) and float(gut[i]) >= 0.0:
			f = Color(0.55, 0.95, 0.45)
		elif int(e[0]) + TREFF < t:
			f = f.darkened(0.45)
		c.draw_rect(Rect2(a, y - 7.0, maxf(8.0, b - a), 14.0), Color(0.08, 0.04, 0.02, 0.8))
		c.draw_rect(Rect2(a + 2.0, y - 5.0, maxf(4.0, b - a - 4.0), 10.0), f)
	c.draw_line(Vector2(x0, r.position.y), Vector2(x0, r.end.y), GOLD, 4.0)


## Eine Textzeile, Mitte bei m. t < 0: nur Vorschau, sonst ist Gesungenes golden und das Glühwürmchen hüpft
func _zeile(c: Control, z: int, m: Vector2, gr: int, t: int, breit: float) -> void:
	var ze: Dictionary = zeilen[z]
	var fo: Font = main.font_bold
	var br := []
	var ges := 0.0
	for s in ze.silben:
		br.append(fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x)
		ges += br[-1]
	if ges > breit:
		gr = int(gr * breit / ges)
		for k in br.size():
			br[k] *= breit / ges
		ges = breit
	var x := m.x - ges * 0.5
	var mitten := []
	for k in ze.silben.size():
		var i: int = mini(int(ze.von) + k, int(ze.bis))
		var f := Color(CREME, 0.62)
		if t >= 0:
			f = GOLD if int(toene[i][0]) <= t else CREME
			if int(toene[i][0]) <= t and t < int(toene[i][0]) + int(toene[i][1]):
				f = Color(1, 1, 0.75)
		schrift(c, ze.silben[k], Vector2(x, m.y), gr, f)
		mitten.append(x + (float(br[k]) - 8.0) * 0.5)
		x += br[k]
	if t < 0:
		return
	var i0: int = ze.von
	while i0 < int(ze.bis) and int(toene[i0 + 1][0]) <= t:
		i0 += 1
	var a: Vector2 = Vector2(mitten[i0 - int(ze.von)], m.y - gr - 6.0)
	if t < int(toene[i0][0]):  # Anlauf vor der ersten Silbe
		var u := clampf(1.0 - (int(toene[i0][0]) - t) / 600.0, 0.0, 1.0)
		a += Vector2(-60.0 * (1.0 - u), -26.0 * sin(u * PI))
	elif i0 < int(ze.bis):
		var u := clampf(float(t - int(toene[i0][0])) / maxf(1.0, int(toene[i0 + 1][0]) - int(toene[i0][0])), 0.0, 1.0)
		a = a.lerp(Vector2(mitten[i0 + 1 - int(ze.von)], a.y), u) + Vector2(0, -20.0 * sin(u * PI))
	c.draw_circle(a, 13.0, Color(1, 0.95, 0.4, 0.28))
	c.draw_circle(a, 7.0, Color(1, 0.97, 0.62))


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible or phase == "noten" or ich_id() in saenger:
		return []
	return ["mikro"] if fk.schaut(node.global_position + Vector3(0, 1.1, 0), 4.2, 0.88) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	return "[E] Karaoke mit der Band" if phase == "" else "[E] Mitsingen!"


func use(_t: Array) -> void:
	if phase == "singt":
		req_mit.rpc_id(1)
	elif phase == "":
		fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "KARAOKE AM FEUER"
	g.hinweis(body, "Such dir ein Lied aus. Der Text läuft unten mit, und die Frösche geben am Ende Punkte. Freunde können jederzeit am Mikrofon einsteigen.")
	var ra: GridContainer = g.raster(body)
	var d: Dictionary = main.prog.get("karaoke", {})
	for i in LIEDER.size():
		var nr_: int = i
		var txt := tr(LIEDER[i].wie)
		if d.has(str(i)):
			txt += "\n" + tr("Rekord: [b]%d von 30[/b] von %s" % [int(d[str(i)][0]), g.roh(str(d[str(i)][1]))])
		g.kachel(ra, LIEDER[i].bild, [g.GOLD, Color(0.95, 0.6, 0.35), Color(0.55, 0.65, 0.95), Color(0.5, 0.8, 0.4)][i], LIEDER[i].t, txt, [["Singen", phase == "" and not main.band_pause(), func(): req_start.rpc_id(1, nr_)]])
	if main.band_pause():
		g.hinweis(body, "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder.")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://uebersetzung/en.json"))
	for l in LIEDER:
		for z in l.z:
			var anz := 0
			var dauer := 0.0
			for t in str(z[1]).split(" "):
				anz += int(not t.begins_with("R"))
				dauer += float(t.split("-")[1]) if "-" in t else 1.0
			for s in [z[0], str(en.get(z[0], ""))]:
				if silben(s).size() != anz or absf(dauer - 8.0) > 0.01:
					f.append("karaoke %s (%s): Silben %d, Töne %d, Schläge %.1f" % [z[0], s, silben(s).size(), anz, dauer])
	for i in LIEDER.size():
		_laden(i)
		var s: Dictionary = main.juke.SATZ.satz(als_lied(i))
		var rosi := 0
		for k in range(0, s.ev.size(), 5):
			rosi += int(s.ev[k + 1] == main.juke.SATZ.ROSI)
		if rosi < toene.size() * 0.9:
			f.append("karaoke Lied %d: Rosi singt %d von %d" % [i, rosi, toene.size()])
	_laden(0)
	saenger = [1, 7]
	if dran(0) != 1 or dran(2) != 0 and not zeilen[2].alle and dran(2) == dran(3):
		f.append("karaoke reihum")
	saenger = [1]
	if dran(0) != 1 or not meine(0) and ich_id() == 1:
		f.append("karaoke allein")
	if noten_fuer(100.0, 0.0) != [10, 10, 10] or noten_fuer(0.0, 0.0) != [1, 5, 2]:
		f.append("karaoke noten")
	var alt = main.prog.get("karaoke")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var limit = main.prog.get("tag_limit")
	main.prog.erase("tag_limit")
	main.prog["karaoke"] = {}
	punkte = [100, 90, 80]
	phase = "singt"
	lied_i = 0
	_urteil()
	if phase != "noten" or not main.prog.karaoke.has("0") or main.money <= geld:
		f.append("karaoke urteil %s" % str(main.prog.karaoke))
	main.money = geld
	main.inv[1] = inv
	phase = ""
	saenger = []
	for z in [["karaoke", alt], ["tag_limit", limit]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	# die Sachen kommen einzeln und nie vor ihrer Zone
	var d0: Dictionary = main.prog.get("spass169", {"da": [], "t": 0.0}).duplicate(true)
	var uz: int = main.unlocked_zone
	main.unlocked_zone = 1
	main.prog["spass169"] = {"da": [], "t": 99999.0}
	var r170 = main.prog.get("r170")
	main.prog.erase("r170")   # Update 178: die andere Reihe (neuort.gd) darf hier nicht bremsen
	_reihum(1.0)
	var zu_frueh: int = main.prog.spass169.da.size()
	main.unlocked_zone = 9
	_reihum(1.0)
	_reihum(1.0)
	if zu_frueh != 0 or main.prog.spass169.da != ["schwein"]:
		f.append("spass169 Reihenfolge %d %d" % [zu_frueh, main.prog.spass169.da.size()])
	# Update 206: auch wenn drüben schon alles steht, muss es hier weitergehen
	main.prog["spass169"] = {"da": [], "t": 99999.0}
	main.prog["r170"] = {"n": fk.tierhof.REIHE.size(), "t": 0.0}
	fk.tierhof._reihum(PAUSE_ANDERE + 1.0)
	_reihum(1.0)
	if main.tutor == null or main.tutor.fertig():
		if main.prog.spass169.da.is_empty():
			f.append("spass169 bleibt nach dem Rathaus stehen")
	main.prog.erase("r170")
	# Update 178: die Uhr läuft einfach schnell, nicht dreimal (konzert, bandtour, klangholz haben auch nr 0)
	main.prog["spass169"] = {"da": [], "t": 0.0}
	for x in [self, fk.konzert, fk.bandsuche, fk.klangholz, fk.bandtour, fk.bowling]:
		x.ort_da()
	if float(main.prog.spass169.t) > get_process_delta_time() * 1.5:
		f.append("spass169 Uhr zählt mehrfach")
	if r170 != null:
		main.prog["r170"] = r170
	main.unlocked_zone = uz
	main.prog["spass169"] = d0
	return f


func posen() -> void:
	var ma = main
	var fe := feuer()
	ma.shot_posen.append(["ka_ort", func():
		ma.day_time = 0.74
		ma._pose(fe + Vector3(-1.5, 0.2, -6.4), node.global_position + Vector3(0, 0.9, 0), -0.1)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["ka_fenster", func():
		ma._pose(fe + Vector3(0.6, 0.2, -4.2), node.global_position + Vector3(0, 0.9, 0), -0.1)
		fk.zeig_fenster(self)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["ka_singt", func():
		ma.open_overlay("")
		ma.day_time = 0.8
		ma._pose(node.global_position + Vector3(0.1, 0.2, 0.0), fe + Vector3(-4, 0.6, 0), -0.12)
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		req_start(0)
		ma.ui_root.visible = true
		var c := Camera3D.new()
		c.name = "KaKamera"
		ma.add_child(c)
		c.global_position = fe + Vector3(-1.2, 2.3, -4.6)
		c.look_at(fe + Vector3(3.6, 1.0, -0.6))
		c.make_current()
		await get_tree().create_timer(1.0).timeout
		while jetzt() < int(zeilen[1].ab) + 1100:
			for i in toene.size():
				if absi(int(toene[i][0]) - jetzt()) < 50 and float(gut[i]) < 0.0:
					druck(true)
			await get_tree().process_frame])
	ma.shot_posen.append(["ka_noten", func():
		punkte = [92, 88, 95]
		_urteil()
		var c: Camera3D = ma.get_node("KaKamera")
		c.global_position = fe + Vector3(-1.0, 1.7, -0.7)
		c.look_at(fe + Vector3(-4.6, 0.75, -0.75))
		await get_tree().create_timer(5.0).timeout])
