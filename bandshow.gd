extends "res://spassort.gd"
## Runde 216 Band-Show, im Konzertsaal um die Band herum (gezeichnet in bandbuehne.gd):
## - Schlusswirbel: ist das Lied vorbei, hauen alle vier Sekunden lang auf alles. Jeder Druck zählt für alle zusammen, danach kracht es. Der Rekord je
##   Bandgröße bleibt: main.prog.bandshow {w: {"2": [Schläge, Namen]}, r: so oft kam der Waldriese}. Lohn und Sterne ändern sich nicht.
## - Affen mit Trommeln: wer gut trifft, holt sie dazu. Geht etwas daneben, trommeln sie Unsinn.
## - Tiere, die schon tanzen (banddschungel.gd), singen in goldenen Stellen und beim Harz den Akkord mit. Affen springen ins Publikum.
## - Bass, Tuba und Pauke: tiefe Töne lassen den Boden beben und wecken den Waldriesen hinter der Bühne. In der freien Stelle hat der Bass sein Solo.
## Jeder Rechner rechnet das meiste selbst aus den Treffern, die ohnehin alle bekommen (bandheld.tat). Nur Rekorde und den Riesen zählt der Host.

const SATZ := preload("res://bandsatz.gd")
const BN := preload("res://bandnoten.gd")
const BUEHNE := preload("res://bandbuehne.gd")
const FARBEN := preload("res://banddschungel.gd").FARBEN
const WIRBEL_MS := 4200
const WIRBEL_AB := 150          # so lange nach dem letzten Ton geht es los
const WIRBEL_ENG := 45          # schneller als so viele ms zählt dieselbe Taste nicht
const WIRBEL_MAX := 130         # so viel nimmt der Host einem Spieler höchstens ab
const AFFEN_AB := [8, 8, 18, 18]   # ab dieser Serie setzt der Affe ein
const UNSINN_S := 2.6
const TIEF := 41                # Ronnys Töne bis hier lassen den Boden beben
const WACH_JE := 0.028          # so viel wacher wird der Riese von einem tiefen Ton, den ein Spieler trifft
const SPRUNG_AB := [20, 45, 70, 100, 140, 180, 230]
const SPRUNG_S := 7.5
const FEUERWERK := [Color(1.0, 0.22, 0.12), Color(1.0, 0.7, 0.1), Color(0.25, 1.0, 0.3), Color(0.7, 0.25, 1.0), Color(0.15, 0.6, 1.0)]
const RIESE_SCHMUCK := [[3, 1], [7, 0], [12, 4]]   # so oft geweckt: das trägt er

# Schlusswirbel
var schlaege := {}              # Spieler -> Schläge in diesem Wirbel
var wirbel_key := -1            # Beginn des Liedes, zu dem schlaege gehört
var krach_key := -1
var letzt := {}                 # Taste -> ms
var wirbel_i := 0
var ansage := ""
var ansage_t := 0.0
# Affen
var affen: Array = []
var fliegt: Array = []
var unsinn_t := 0.0
var schlag_i := -1
# Lied
var key := -1
var gold: Array = []
var stark := 0.0                # wie viel gerade los ist (0 bis 1)
var sprung_i := 0
var gesang_i := -1
var saenger: Array = []
var saenger_i := 0
var solo_wer := 0               # Spieler mit Bass-Solo, -1 = Ronny, 0 = keiner
var solo_orte: Array = []       # Stellen, an denen Fritz schweigt und der Bass führt
# Riese
var wach := 0.0
var geweckt := false
var riese_key := -1             # Host
var bild: RefCounted = null
var schnarch_t := 4.0


func _init() -> void:
	for i in 4:
		affen.append({"da": 0.0, "links": 0.0, "rechts": 0.0, "nick": 0.0, "kopf": 0.0, "hops": 0.0, "hand": i % 2})
	for i in 3:
		fliegt.append({"an": false, "t": 0.0, "seite": 1.0, "p": Vector3.ZERO, "dreh": 0.0, "kipp": 0.0, "weit": 1.0})


func daten() -> Dictionary:
	return main.prog.get("bandshow", {"w": {}, "r": 0})


# ---------------------------------------------------------------- Lage im Lied

## Spielt gerade jemand ein richtiges Lied mit?
func dabei() -> bool:
	return not fk.bandheld.wer.is_empty() and not main.juke.auto and not main.juke.lied.is_empty()


func _ende() -> int:
	return int(main.juke.lied.get("ende", 0)) + WIRBEL_AB


func wirbelt(nach := 0) -> bool:
	if not main.juke.playing or not dabei():
		return false
	var t: int = main.juke.jetzt()
	return t >= _ende() and t < _ende() + WIRBEL_MS + nach


## bandheld._bahn_tick: die Karte mit den Sternen kommt erst nach dem Wirbel
func wartet(t: float) -> bool:
	return main.juke.playing and dabei() and t < _ende() + WIRBEL_MS + 700


func _neues_lied() -> void:
	key = main.juke.start_ms
	schlaege = {}
	letzt = {}
	gold = BN.stellen(main.juke.lied.get("schlag", PackedInt32Array()))
	solo_orte = solo_stellen(main.juke.lied)
	sprung_i = 0
	schlag_i = -1
	gesang_i = -1
	wach = minf(wach, 0.2)
	geweckt = false


## Wo Fritz mindestens fünf Sekunden Pause hat und Ronny dabei weiterspielt, ist es ein Bass-Solo
static func solo_stellen(lied: Dictionary) -> Array:
	var out := []
	var ev: PackedInt32Array = lied.get("ev", PackedInt32Array())
	var ab := -1
	var bass := 0
	for i in ev.size() / SATZ.FELD:
		var w := ev[i * SATZ.FELD + 1]
		if w == SATZ.RONNY:
			bass += 1
		elif w == SATZ.FRITZ:
			var t := ev[i * SATZ.FELD]
			if ab >= 0 and t - ab >= 5000 and bass >= 8:
				out.append([ab, t])
			ab = t + ev[i * SATZ.FELD + 3]
			bass = 0
	return out


## Wer hat gerade das Bass-Solo? Spieler-Nummer, -1 = Ronny, 0 = keiner
func _solo(t: float) -> int:
	if not main.juke.playing or not dabei():
		return 0
	var bassist := 0
	for s in fk.bandheld.wer:
		if fk.bandheld.wer[s][0] == SATZ.RONNY:
			bassist = s
	if bassist != 0 and fk.bandheld.frei.welche(t) >= 0:
		return bassist
	for o in solo_orte:
		if t >= o[0] and t < o[1]:
			return bassist if bassist != 0 else -1
	return 0


## bandspiel.gd: im Bass-Solo spielen nur Bass und Trommeln
func leise(w: int) -> bool:
	return solo_wer > 0 and w in [SATZ.FRITZ, SATZ.TIKI, SATZ.ROSI, SATZ.FINE]


# ---------------------------------------------------------------- Schlusswirbel

## Aus bandheld.druck. true: der Druck gehört zum Wirbel
func wirbel_druck(saite: int, l: RefCounted) -> bool:
	if not wirbelt():
		return false
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(letzt.get(saite, -999)) < WIRBEL_ENG:
		return true
	letzt[saite] = jetzt
	var b: Node = fk.bandheld
	var ich: int = main._my_id()
	var um: int = b.frei.hoehe(l.noten)
	var p: int = b.frei.ton(main.juke.lied, b.wer[ich][0], saite, main.juke.lied.ende - 100, um, randi() % 4)
	b.frei.klingt(ich, saite, p)   # zählt über schlag()
	b.tat.rpc(b.FREI, saite + p * 4, int(l.punkte), l.serie)
	return true


## Aus bandfrei.klingt, auf jedem Rechner: dieser Spieler hat einmal zugeschlagen
func schlag(s: int) -> void:
	if wirbelt(700) and int(schlaege.get(s, 0)) < WIRBEL_MAX:
		if schlaege.is_empty():
			wirbel_key = main.juke.start_ms
		schlaege[s] = int(schlaege.get(s, 0)) + 1


func summe() -> int:
	return schlaege.values().reduce(func(a, x): return a + x, 0)


func rekord(n: int) -> Array:
	return daten().w.get(str(n), [0, ""])


func _host_wirbel() -> void:
	var n: int = fk.bandheld.wer.size()
	var alle := summe()
	if n < 1 or alle < 1:
		return
	var alt: int = int(rekord(n)[0])
	if alle > alt:
		var namen := ", ".join(fk.bandheld.wer.keys().map(func(s): return main._pname(s))).left(80)
		var d := daten().duplicate(true)
		d.w[str(n)] = [alle, namen]
		main.prog["bandshow"] = d
		main.sync_prog.rpc(main.prog)
	wirbel_aus.rpc(alle, alt)


@rpc("authority", "call_local", "reliable")
func wirbel_aus(alle: int, alt: int) -> void:
	if headless or not fk.bandheld.spiele:
		return
	ansage = tr("Neuer Rekord im Schlusswirbel: %d Schläge!") % alle if alle > alt else tr("%d Schläge im Schlusswirbel! Euer Rekord: %d") % [alle, alt]
	ansage_t = 3.4


func _wirbel(_delta: float) -> void:
	var juke = main.juke
	juke.nach = WIRBEL_MS if dabei() else 0
	if not juke.playing or not dabei():
		return
	var t: int = juke.jetzt()
	if krach_key != juke.start_ms and t >= _ende() + WIRBEL_MS:
		krach_key = juke.start_ms
		_krach()
	if headless or not fk.bandheld.spiele or not wirbelt():
		wirbel_i = 0
		return
	var teil := float(t - _ende()) / WIRBEL_MS
	var soll := int(teil * 26.0 + teil * teil * 22.0)   # die Trommeln werden immer schneller
	if soll > wirbel_i:
		wirbel_i = soll
		main.bandspiel.klang_von(SATZ.BONGO, [SATZ.SLAP, SATZ.HOCH, SATZ.MITTE, SATZ.TIEF][soll % 4], 100, int(lerpf(60.0, 110.0, teil)), -3.0)
		if soll % 12 == 0:
			main.bandspiel.klang_von(SATZ.QUAKI, SATZ.BECKEN, 400, 80, -4.0)


## Der letzte Schlag: alles auf einmal
func _krach() -> void:
	if multiplayer.is_server():
		get_tree().create_timer(0.6).timeout.connect(_host_wirbel)   # die letzten Schläge der Freunde sind noch unterwegs
	if headless or bild == null or not fk.bandheld.spiele:
		return
	for w in [[SATZ.BONGO, SATZ.CONGA], [SATZ.QUAKI, SATZ.BECKEN]]:
		main.bandspiel.klang_von(w[0], w[1], 900, 120, 2.0)
	var akk: Array = main.juke.akkord(main.juke.lied.ende - 100)
	main.bandspiel.klang_von(SATZ.RONNY, 28 + posmod(int(akk[0]) - 28, 12), 1500, 115, 2.0)
	main.bandspiel.klang_von(SATZ.FRITZ, 40 + posmod(int(akk[0]) - 40, 12), 1500, 84, 1.0)
	_singen(4, 1500)
	fk.bandheld.fest_bis = Time.get_ticks_msec() + 3500
	feuerwerk(4)
	beben(1.0)
	springen(2)
	main.play_sfx("applaus", main.drum_p, -3.0)
	var a: Transform3D = main.dorf.anker_xf()
	main.confetti_at(a * Vector3(5.0, 3.0, 0))


# ---------------------------------------------------------------- Feuerwerk, Affen im Publikum

func feuerwerk(n: int) -> void:
	if bild == null:
		return
	var f := FEUERWERK
	for i in n:
		bild.schuss(true, Vector3(9.5, randf_range(3.6, 4.8), [-6.5, 6.5, -10.5, 10.5][i % 4] + randf_range(-1.0, 1.0)), f[(i + sprung_i) % f.size()], i * 0.28)
	main.play_sfx("rakete", main.drum_p, -9.0)
	get_tree().create_timer(0.5).timeout.connect(func(): main.play_sfx("feuerwerk", main.drum_p, -5.0))
	if n > 2:
		get_tree().create_timer(1.0).timeout.connect(func(): main.play_sfx("feuerwerk", main.drum_p, -6.0, 0.85))


func fontaenen() -> void:
	if bild == null:
		return
	for i in 4:
		bild.schuss(false, BUEHNE.FONTAENEN[i], FEUERWERK[1], 0.12 * (i / 2))
	main.play_sfx("zisch", main.drum_p, -10.0, 1.3)


func lied_farben() -> Array:
	if main.bandspiel.hart.an:
		return BUEHNE.HART_FARBEN
	var f: Array = FARBEN[posmod(str(main.juke.title).hash(), FARBEN.size())]
	return [f[0], f[1], f[0].lerp(Color(1.0, 0.8, 0.4), 0.6)]


func springen(n: int) -> void:
	for f in fliegt:
		if n > 0 and not f.an:
			f.an = true
			f.t = 0.0
			f.seite = -1.0 if (sprung_i + n) % 2 == 0 else 1.0
			f.weit = randf_range(0.7, 1.0)
			n -= 1
			main.play_sfx("huiii", main.drum_p, -7.0, randf_range(1.1, 1.35))


## Anlauf auf der Bühne, Sprung im Bogen, dann tragen ihn die Tiere auf den Händen am Rand entlang. Tanzt dort noch keiner, plumpst er in den Farn
func _fliegen(delta: float) -> void:
	for f in fliegt:
		if not f.an:
			continue
		var alt: float = f.t
		f.t += delta
		var t: float = f.t
		var los := Vector3(5.8, 0.9, f.seite * 2.4)
		var w := deg_to_rad(f.seite * 34.0)
		var auf := Vector3(cos(w), 0, sin(w)) * 10.6 + Vector3(0, 2.0, 0)
		var traegt: bool = fk.banddschungel.da.size() >= 3
		if t < 1.1:
			var q := t / 1.1
			f.p = los.lerp(auf, q) + Vector3(0, sin(q * PI) * 2.1, 0)
			f.kipp = lerpf(-1.2, 0.0, q)
			f.dreh = PI / 2.0 + q * TAU
		elif traegt and t < SPRUNG_S - 0.8:
			var q := (t - 1.1) / (SPRUNG_S - 1.9)
			w = deg_to_rad(f.seite * lerpf(34.0, 80.0 * f.weit, q))
			f.p = Vector3(cos(w) * 10.9, 2.0 + 0.16 * absf(sin(t * 6.5)), sin(w) * 10.9)
			f.kipp = 0.12 * sin(t * 6.5)
			f.dreh = f.seite * 0.6 + t * 1.1
		else:
			if alt < 1.1 or f.p.y > 1.9:
				main.play_sfx("plumps" if not traegt else "kicher", main.drum_p, -8.0)
			f.p += Vector3(0, -delta * 5.0, 0)
			f.kipp += delta * 3.0
			if f.p.y < -1.6:
				f.an = false


# ---------------------------------------------------------------- Affen mit Trommeln

func _serie() -> int:
	return fk.bandheld.pkt.values().reduce(func(a, x): return maxi(a, int(x[1])), 0)


## Aus bandheld.schief: jemand hat danebengegriffen
func daneben() -> void:
	if affen[0].da > 0.4 and unsinn_t <= 0.0:
		unsinn_t = UNSINN_S
		main.play_sfx("br_affe", main.drum_p, -12.0, 1.2)


func _trommeln(delta: float) -> void:
	var juke = main.juke
	var serie := _serie()
	var spielt: bool = juke.playing and dabei()
	var wirbel := wirbelt()
	unsinn_t = maxf(0.0, unsinn_t - delta)
	var puls: float = juke.puls()
	var halb := int(floorf(puls * 2.0))
	var neu: bool = halb != schlag_i and spielt and juke.jetzt() >= 0
	schlag_i = halb
	for i in affen.size():
		var a: Dictionary = affen[i]
		var will: bool = wirbel or fk.bandmehr.frage.an or spielt and (serie >= AFFEN_AB[i] or a.da > 0.3 and unsinn_t > 0.0)
		a.da = move_toward(a.da, 1.0 if will else 0.0, delta * (1.6 if will else 0.5))
		a.links = move_toward(a.links, 0.0, delta * 5.0)
		a.rechts = move_toward(a.rechts, 0.0, delta * 5.0)
		a.nick = move_toward(a.nick, 0.0, delta * 4.0)
		a.hops = 0.0
		a.kopf = move_toward(a.kopf, 0.0, delta * 3.0)
		if a.da < 0.6:
			continue
		if wirbel or unsinn_t > 0.0:
			if randf() < delta * 13.0:   # jeder haut, wann er will
				var h := "links" if randf() < 0.5 else "rechts"
				a[h] = 1.0
				a.kopf = randf_range(-1.0, 1.0)
				if i < 2:
					main.play_sfx(["bongo", "holzblock", "fass"][randi() % 3] if not wirbel else "bongo", main.drum_p, -13.0, randf_range(0.7, 1.7))
			a.hops = 0.12 * absf(sin(Time.get_ticks_msec() * 0.02 + i)) if wirbel else 0.0
		elif neu and (halb % 2 == 0 or i < 2):
			a.hand = 1 - a.hand
			a["links" if a.hand == 0 else "rechts"] = 1.0
			a.nick = 1.0 if halb % 2 == 0 else 0.4
	if neu and unsinn_t <= 0.0 and not wirbel and affen[0].da > 0.6:
		var voll: bool = affen[2].da > 0.6
		main.play_sfx("bongo", main.drum_p, (-15.0 if halb % 4 == 2 else -19.0) + (2.0 if voll else 0.0), [0.75, 1.1, 0.95, 1.3][posmod(halb, 4)], true)


# ---------------------------------------------------------------- Tiere singen

## So viele Stimmen singen jetzt den Akkord, je Tier eine
func _singen(n: int, dauer: int) -> void:
	var tiere: Array = fk.banddschungel.da
	if tiere.is_empty() or headless:
		return
	var akk: Array = main.juke.akkord(main.juke.jetzt())
	for i in mini(n, tiere.size()):
		var tier: int = tiere[(i + absi(gesang_i)) % tiere.size()]
		var note: int = [57, 62, 66, 69][i % 4]
		note = note + posmod(int(akk[0]) + [0, int(akk[2]), int(akk[1]), 0][i % 4] - note, 12)
		stimme(tier, note, -13.0, dauer, [1.0, 1.004, 0.997, 1.002][i % 4])


## Ein Tier am Waldrand singt diesen Ton, über ihm steigt eine Note auf
func stimme(tier: int, note: int, db: float, dauer: int, fein: float) -> void:
	if headless or bild == null:
		return
	if saenger.is_empty():
		for i in 8:
			var p := AudioStreamPlayer3D.new()
			p.unit_size = 12.0
			p.max_distance = 80.0
			p.max_db = 0.0
			p.bus = main.juke.band_bus()
			add_child(p)
			saenger.append(p)
	if tier in [3, 4, 8]:   # Elefant, Gorilla und Krokodil brummen eine Oktave tiefer
		note -= 12
	var kl: Array = main.juke.klang(main.juke.STIMME + note)
	saenger_i = (saenger_i + 1) % saenger.size()
	var wo: Vector3 = fk.banddschungel.platz(tier)
	saenger[saenger_i].global_position = bild.wurzel.global_transform * wo + Vector3(0, 2, 0)
	main.juke.halte(saenger[saenger_i], kl[0], kl[1] * fein, db, dauer, 220)
	bild.note(wo + Vector3(0, 3.0, 0))


## Eine kurze Ansage in der Mitte
func sagen(t: String) -> void:
	ansage = t
	ansage_t = 3.2


func _gesang() -> void:
	var juke = main.juke
	if not juke.playing or fk.banddschungel.da.is_empty() or wirbelt():
		return
	var t: float = fk.bandheld.zeit()
	var laut: bool = fk.bandheld.springt() or fk.bandheld.frei.feiert() or _serie() >= 6 and gold.any(func(o): return t >= o[0] and t < o[1])
	var zwei := int(floorf(juke.puls() / 2.0))
	if laut and zwei != gesang_i:
		gesang_i = zwei
		_singen(3, juke.beat_ms * 2 - 160)


# ---------------------------------------------------------------- Bass: Boden, Riese

func beben(kraft: float) -> void:
	if bild:
		bild.beben(kraft)


## Alle Rechner, aus bandheld._getroffen und bandfrei.klingt: dieser Spieler hat einen Ton getroffen
func getroffen(s: int, ton: int) -> void:
	if not fk.bandheld.wer.has(s):
		return
	var w: int = fk.bandheld.wer[s][0]
	if w == SATZ.RONNY and ton <= TIEF + 7 or w in [10, 15]:
		var tief := clampf((TIEF + 12 - ton) / 24.0, 0.35, 1.0) if w == SATZ.RONNY else 0.6
		beben(tief)
		wach = minf(1.0, wach + WACH_JE * (0.6 + tief) * (1.5 if solo_wer > 0 else 1.0))


## Was die Band von selbst spielt, bebt nur ein wenig
func _band_ton(w: int, n: int, _dauer: int, _m: int) -> void:
	if bild and w == SATZ.RONNY and n <= TIEF and fk.bandheld.spiele and fk.bandheld.stimme(w) == 0:
		beben(0.45 if main.bandspiel.hart.an else 0.2)


func riese_schmuck() -> int:
	var r: int = int(daten().r)
	var k := -1
	for e in RIESE_SCHMUCK:
		if r >= e[0]:
			k = e[1]
	return k


func _wecken(delta: float) -> void:
	wach = maxf(0.0, wach - delta * (0.012 if main.juke.playing else 0.15))
	if wach >= 0.97 and not geweckt:
		geweckt = true
		wach = 1.0
		if multiplayer.is_server():
			_host_riese()
	if geweckt and main.juke.playing:   # einmal wach, bleibt er bis zum Ende vom Lied
		wach = maxf(wach, 0.9)
	if headless or bild == null:
		return
	schnarch_t -= delta
	if schnarch_t <= 0.0:
		schnarch_t = randf_range(9.0, 15.0)
		if wach < 0.12 and not main.juke.playing:
			main.play_sfx("gast_schnarch", main.drum_p, -14.0, 0.55)


func _host_riese() -> void:
	if riese_key == main.juke.start_ms:
		return
	riese_key = main.juke.start_ms
	var d := daten().duplicate(true)
	d.r = int(d.r) + 1
	main.prog["bandshow"] = d
	main.sync_prog.rpc(main.prog)
	riese_da.rpc(int(d.r))


@rpc("authority", "call_local", "reliable")
func riese_da(r: int) -> void:
	geweckt = true
	wach = 1.0
	if headless or not fk.bandheld.spiele:
		return
	ansage = tr("Der Bass hat den Waldriesen geweckt!") if r == 1 else (tr("Der Waldriese hat etwas Neues zum Anziehen!") if RIESE_SCHMUCK.any(func(e): return e[0] == r) else tr("Der Waldriese rockt mit!"))
	ansage_t = 3.2
	main.play_sfx("grunz", main.drum_p, -2.0, 0.45)
	beben(1.0)


# ---------------------------------------------------------------- Jedes Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or main.prog.is_empty() or main.dorf == null or fk.bandheld == null:
		return
	_wirbel(delta)
	var b: Node = fk.bandheld
	if main.juke.playing and not main.juke.lied.is_empty() and key != main.juke.start_ms:
		_neues_lied()
	solo_wer = _solo(b.zeit())
	_wecken(delta)
	if headless or not b.spiele or not b.ruhe.an:
		return
	if bild == null:
		_bauen()
	ansage_t = maxf(0.0, ansage_t - delta)
	_trommeln(delta)
	_gesang()
	_fliegen(delta)
	var serie := _serie()
	if main.juke.playing and sprung_i < SPRUNG_AB.size() and serie >= SPRUNG_AB[sprung_i]:
		sprung_i += 1
		springen(1 if sprung_i < 4 else 2)
		if sprung_i % 2 == 0:
			fontaenen()
	var t: float = b.zeit()
	var harz: bool = b.springt() or b.frei.feiert()
	var ziel := 1.0 if harz or wirbelt() else clampf(0.25 + serie * 0.02, 0.25, 0.8) if main.juke.playing else 0.15
	if ziel > 0.95 and stark < 0.8 and main.juke.playing and not wirbelt():   # Harz gezündet oder freies Spiel gefeiert
		feuerwerk(3)
		fontaenen()
		stark = 0.95
	stark = move_toward(stark, ziel, delta * 0.9)
	bild.bild(delta, {"puls": main.juke.puls() * (3.0 if wirbelt() and not main.cfg.sanft else 1.0), "stark": stark, "sanft": bool(main.cfg.sanft), "solo": _solo_ort(), "farben": lied_farben(), "wach": wach})


func _solo_ort() -> Variant:
	if solo_wer == 0:
		return null
	if solo_wer < 0 or not fk.bandheld.bahnen.has(solo_wer):
		return bild.wurzel.to_local(main.dorf.ronny.global_position)
	return bild.wurzel.to_local(fk.bandheld.bahnen[solo_wer].n.global_transform * Vector3(0, 0, -3.6))


func _bauen() -> void:
	bild = BUEHNE.new()
	bild.main = main
	bild.s = self
	bild.bauen(fk.bandheld.ruhe.saal.saal, fk.bandheld.ruhe.saal.BIT)
	main.juke.ton_an.connect(_band_ton)


## bandheld.im_weg: dort sitzen die Affen, die Leute aus dem Camp machen Platz
func im_weg(p: Vector3) -> bool:
	if fk.bandheld.wer.is_empty() or fk.bandheld.ruhe.saal.saal == null:
		return false
	var o: Vector3 = fk.bandheld.ruhe.saal.saal.global_transform.affine_inverse() * p
	return BUEHNE.AFFEN.any(func(a): return Vector2(a.x - o.x, a.z - o.z).length() < 1.1) or BUEHNE.BOXEN.any(func(a): return Vector2(a.x - o.x, a.z - o.z).length() < 1.2)


## Aus bandheld_bild.gd: der Wirbel und kurze Ansagen. true: die Mitte oben ist belegt
func ansagen(a: Control, g: Vector2) -> bool:
	var m := Vector2(g.x * 0.5, g.y * 0.2)
	if wirbelt():
		var teil := float(main.juke.jetzt() - _ende()) / WIRBEL_MS
		var n := summe()
		var rek: int = int(rekord(fk.bandheld.wer.size())[0])
		var gr := 44.0 + 6.0 * sin(a.seit * 26.0)
		a._text(tr("Schlusswirbel! Haut auf alles!"), m, int(gr * (0.75 if main.mobile else 0.9)), a.GOLD, true)
		a._text(str(n), m + Vector2(0, 62), 54, a.CREME, true)
		var r := Rect2(m.x - 150, m.y + 78, 300, 16)
		a.draw_rect(r.grow(3), Color(0.2, 0.1, 0.04))
		a.draw_rect(r, Color(0.42, 0.27, 0.15))
		a.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(1.0 - teil, 0.0, 1.0), r.size.y)), a.GOLD)
		if rek > 0:
			a._text(tr("Euer Rekord: %d") % rek, m + Vector2(0, 122), 20, a.CREME, true)
		return true
	if ansage_t > 0.0:
		a._text(ansage, m, 30, Color(a.GOLD, minf(1.0, ansage_t * 3.0)), true)
		return true
	return false


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for t in ["Trommelaffe", "Springaffe", "Riese", "RiesenHand", "Boxenturm", "Span", "Note", "Topf", "Kopf0", "Kopf1", "Kopf2", "Kopf3", "Kopf4", "Saege", "Bogen", "Taktaxt"]:
		if main.glb_mesh(BUEHNE.GLB, t) == null:
			f.append("bandshow: Modell %s fehlt" % t)
	var J := preload("res://jukebox.gd")
	for x in J.SONGS:
		if x.get("hart", false):
			var o := solo_stellen(SATZ.satz(J.text_notes(x.n, x.bpm)))
			if o.is_empty() or o.any(func(e): return e[1] - e[0] > 30000):
				f.append("bandshow: %s hat kein gutes Bass-Solo %s" % [x.t, o])
	var b: Node = fk.bandheld
	var juke = main.juke
	var ich: int = main._my_id()
	var merk := [main.prog.get("bandshow"), b.wer, juke.playing, juke.auto, juke.start_ms, juke.lied, schlaege]
	main.prog.erase("bandshow")
	juke.lied = {"ende": 60000, "schlag": PackedInt32Array(), "akk": PackedInt32Array(), "ev": PackedInt32Array()}
	juke.playing = true
	juke.auto = false
	juke.start_ms = Time.get_ticks_msec() - 60000 - WIRBEL_AB - 300
	b.wer = {}
	schlaege = {}
	schlag(ich)
	if wirbelt() or summe() != 0:
		f.append("bandshow: Wirbel ohne Spieler")
	b.wer = {ich: [SATZ.RONNY, 0, 0, 0], 77: [SATZ.TIKI, 1, 0, 0]}
	if not wirbelt() or not wartet(juke.jetzt()):
		f.append("bandshow: kein Wirbel nach dem Lied")
	for i in 200:
		schlag(77)
	for i in 5:
		schlag(ich)
	if summe() != WIRBEL_MAX + 5:
		f.append("bandshow: Wirbel zählt %d" % summe())
	_host_wirbel()
	if int(rekord(2)[0]) != WIRBEL_MAX + 5 or int(rekord(1)[0]) != 0:
		f.append("bandshow: Rekord falsch %s" % [daten()])
	schlaege = {ich: 3}
	_host_wirbel()
	if int(rekord(2)[0]) != WIRBEL_MAX + 5:
		f.append("bandshow: schlechter Wirbel löscht den Rekord")
	juke.start_ms = Time.get_ticks_msec() - 60000 - WIRBEL_AB - WIRBEL_MS - 5
	if wirbelt():
		f.append("bandshow: Wirbel hört nicht auf")
	wach = 0.0
	geweckt = false
	riese_key = -1
	for i in 200:
		getroffen(77, 60)
	if wach > 0.0:
		f.append("bandshow: die Flöte weckt den Riesen")
	var n := 0
	while wach < 0.97 and n < 200:
		getroffen(ich, 33)
		n += 1
	_wecken(0.01)
	_host_riese()
	if n < 12 or n > 60 or int(daten().r) != 1:
		f.append("bandshow: Riese nach %d Tönen, %s mal" % [n, daten().r])
	wach = 0.0
	geweckt = false
	for e in [["bandshow", merk[0]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	b.wer = merk[1]
	juke.playing = merk[2]
	juke.auto = merk[3]
	juke.start_ms = merk[4]
	juke.lied = merk[5]
	schlaege = merk[6]
	return f


func posen() -> void:
	var b: Node = fk.bandheld
	var szene := func(t: float, da: Array, serie: int):
		await b._szene(SATZ.RONNY, t)
		b.bild_t = t
		b._vor(main._my_id(), t)
		fk.banddschungel.da = da
		b.pkt[main._my_id()] = [4000, serie]
		b.bahnen[main._my_id()].l.serie = serie
	main.shot_posen.append(["bs_show", func():
		await szene.call(15200.0, range(8), 30)
		await get_tree().create_timer(1.5).timeout
		springen(2)
		await get_tree().create_timer(1.6).timeout
		_singen(3, 900)
		feuerwerk(4)
		fontaenen()
		await get_tree().create_timer(0.3).timeout
		set_process(false)   # für das Bild bleibt das Feuerwerk am Himmel stehen
		for i in 8:
			bild.orte[i * 4 + 3] = 1.0 + 0.1 * (i % 4)
		bild.funken.set_shader_parameter("ort", bild.orte)])
	main.shot_posen.append(["bs_riese", func():
		set_process(true)
		main.juke.start_ms = Time.get_ticks_msec() - 15200
		await get_tree().create_timer(0.3).timeout
		main.prog["bandshow"] = {"w": {}, "r": 1}
		geweckt = true
		wach = 1.0
		await get_tree().create_timer(3.5).timeout
		beben(1.0)
		await get_tree().create_timer(0.12).timeout])
	main.shot_posen.append(["bs_unsinn", func():
		unsinn_t = 9.0
		await get_tree().create_timer(0.8).timeout])
