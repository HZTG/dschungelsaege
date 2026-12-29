extends Node
## Update 149: Die Band spielt wirklich, was im Lied steht. jukebox.gd meldet jeden Ton mit Musiker, Note, Dauer und Anschlag,
## hier wird daraus Klang (jeder mit eigenem Instrument) und Bewegung: jede Hand hat eine Liste ihrer Schläge (bandsatz.gd Hand),
## hebt vorher ab und trifft genau mit dem Ton. Wer in einer Stelle nichts zu spielen hat, setzt das Instrument ab und nickt mit.
## Alles nur lokal: jeder Spieler bekommt dasselbe Lied und rechnet denselben Satz.

const SATZ := preload("res://bandsatz.gd")
const HART := preload("res://bandhart.gd")   # Runde 216: verzerrte Gitarre und Freunde
const HOER := 120.0        # weiter weg hört man die anderen nicht mehr (max_distance ihrer Stimmen)
const BILD := 60.0
const FLOETE_AB := Vector3(0, 0.08, -0.33)  # von Tikis Schulter-Achse zur Flöte

var main: Node
var juke: Node
var headless := DisplayServer.get_name() == "headless"
var hand := {}             # wer * 2 + (0 links, 1 rechts) -> SATZ.Hand
var bereit := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1])  # 1 = Instrument oben, 0 = setzt aus
var zahl := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])      # so viele Töne hat jeder gespielt (Prüfung)
var greif: Node3D          # Fritz' linke Hand am Hals
var greif_pos := 0.0
var schnabel: Node3D
var radio_mittel := 0.0
var radio_ms := 0
var radio_hand := 0
var hinweis_da := false
var gehoert := 0.0
var hart: Node
var _pl := {}              # wer -> nächste Stimme im Vorrat


func _ready() -> void:
	for k in 14:
		hand[k] = SATZ.Hand.new()
	hart = HART.new()
	hart.name = "Hart"
	hart.main = main
	hart.juke = juke
	add_child(hart)
	juke.ton_an.connect(_ton)
	juke.los_gehts.connect(_haende_anlegen)


## Neues Lied: jede Hand bekommt ihre Schläge
func _haende_anlegen() -> void:
	for k in 14:
		hand[k] = SATZ.Hand.new()
	var ev: PackedInt32Array = juke.lied.ev
	var zuletzt := {}
	for i in ev.size() / SATZ.FELD:
		var t := ev[i * SATZ.FELD]
		var w := ev[i * SATZ.FELD + 1]
		var n := ev[i * SATZ.FELD + 2]
		var d := ev[i * SATZ.FELD + 3]
		var m := ev[i * SATZ.FELD + 4]
		var alt: int = zuletzt.get(w, 1)
		var re := 1
		match w:
			SATZ.FRITZ:
				if hand[1].t.size() > 0 and t - hand[1].t[-1] < 70:
					continue  # ein Anschlag über mehrere Saiten = eine Bewegung
				hand[0].dazu(t, n, d)
				n = m
			SATZ.BONGO:  # tiefe Trommeln links, hohe rechts, Klatscher und Holz abwechselnd
				re = 0 if n in [SATZ.CONGA, SATZ.TIEF] else (1 if n in [SATZ.MITTE, SATZ.HOCH] else 1 - alt)
			SATZ.QUAKI:
				re = 1 - alt
				if n != SATZ.RASSEL:
					hand[w * 2 + alt].dazu(t, n, d)  # Becken und lange Rassel: beide Arme
			SATZ.FINE:  # abwechselnd, aber die Arme kreuzen sich nicht
				re = 1 - alt
				var andere: SATZ.Hand = hand[w * 2 + alt]
				if andere.t.size() > 0 and ((re == 1) != (n >= andere.w[-1])) and t - andere.t[-1] < 700:
					if t - andere.t[-1] > 110:
						re = alt
		hand[w * 2 + re].dazu(t, n, d)
		zuletzt[w] = re


# ---------------------------------------------------------------- Klang

func spielt(w: int) -> bool:
	var k: String = SATZ.WER[w]
	return main.dorf == null or (main.dorf.spielt(k) and main.dorf.da(k))


func nah(r: float) -> bool:
	var lp = main.local_player
	return lp != null and is_instance_valid(lp) and lp.global_position.distance_to(main.drum_p) < r


func _ton(w: int, n: int, dauer: int, m: int) -> void:
	zahl[w] += 1
	if hart.meins(w, m):   # kommt aus bandhart.gd, auf die Millisekunde genau
		return
	if main.band_pause() or not nah(HOER if w != SATZ.FRITZ else 160.0):
		return
	if main.funktionen and main.funktionen.bandshow.leise(w):
		return
	var ich: int = main.funktionen.bandheld.stimme(w) if main.funktionen else 0  # Update 184: spielt ein Mensch diese Stimme?
	if ich == 2:
		return
	if ich == 0 and not spielt(w):  # Pause: die Melodie (und Fines Stimme aus der Datei) übernimmt Fritz, sonst fehlt sie einfach
		if not (m & SATZ.LEAD or (w == SATZ.FINE and m & SATZ.ECHT)):
			return
		w = SATZ.FRITZ
		n = SATZ.in_lage(n, 55, 83)
		hand[1].frei = Time.get_ticks_msec()
	klang_von(w, n, dauer, m, 3.0 if ich == 1 else 0.0)


## Einen Ton dieses Musikers erklingen lassen
func klang_von(w: int, n: int, dauer: int, m: int, lauter := 0.0) -> void:
	if hart.sofort(w, n, dauer, m, lauter):
		return
	var db := anschlag(m) + lauter
	match w:
		SATZ.FRITZ:
			var lead: bool = m & SATZ.LEAD != 0
			juke.zupfe(juke.saiten, n, not lead, db + (-5.0 if lead else (-13.0 if m & SATZ.AUF else -10.0)), dauer)
		SATZ.RONNY:
			var hoch := n >= 40  # gleichstufig vom nächsten Klang (A1 = MIDI 33, A2 = MIDI 45)
			_klang(main.dorf.pl_bass if main.dorf else [], w, "kontrabass2" if hoch else "kontrabass", pow(2.0, (n - (45 if hoch else 33)) / 12.0), db - 6.0, dauer + 60)
		SATZ.TIKI:
			_gehalten(main.band_pl.get("tukan", []), w, n + juke.FLOETE, db - 8.0, dauer)
		SATZ.ROSI:
			_gehalten(main.band_pl.get("rosi", []), w, n + juke.STIMME, db - 7.0, dauer)
		SATZ.FINE:
			_klang(main.dorf.pl_mar if main.dorf else [], w, "marimba", pow(2.0, (n - 72) / 12.0), db - 8.0, 1100)
		SATZ.BONGO:
			_trommel(n, db)
		SATZ.QUAKI:
			match n:
				SATZ.BECKEN:
					_klang(main.band_pl.get("frosch", []), w, "becken", 1.0, db - 10.0, 1700)
				SATZ.RASSEL_LANG:
					_klang(main.band_pl.get("frosch", []), w, "schelle", 1.0, db - 9.0, 400)
				_:
					_klang(main.band_pl.get("frosch", []), w, "rassel", 1.1, db - 4.0, 200)


## Anschlag 1..127 -> dB: 96 ist normal, leise Töne bleiben hörbar
static func anschlag(m: int) -> float:
	return clampf(linear_to_db((m & 127) / 96.0) * 0.8, -14.0, 2.0)


func _klang(pls: Array, w: int, snd: String, hoehe: float, db: float, dauer: int) -> void:
	if pls.is_empty() or not main.sfx.has(snd):
		return
	_pl[w] = (int(_pl.get(w, 0)) + 1) % pls.size()
	juke.halte(pls[_pl[w]], main.sfx[snd], hoehe, db, dauer)


func _gehalten(pls: Array, w: int, key: int, db: float, dauer: int) -> void:
	if pls.is_empty():
		return
	_pl[w] = (int(_pl.get(w, 0)) + 1) % pls.size()
	var k: Array = juke.klang(key)
	juke.halte(pls[_pl[w]], k[0], k[1], db, maxi(dauer - 25, 70), 70)


## Bongos Trommeln sind auf den Akkord gestimmt, der gerade klingt: Grundton, Quinte, Oktave
func _trommel(n: int, db: float) -> void:
	var ak: Array = juke.akkord(juke.jetzt())
	var grund: float = juke.hz(48 + int(ak[0]))
	db += randf_range(-1.0, 1.0)
	match n:
		SATZ.CONGA:
			_schlag("conga", oktave(grund / 2.0 / 96.0), db - 6.0)
		SATZ.TIEF:
			_schlag("bongo", oktave(grund / 150.0), db - 9.0)
		SATZ.MITTE:
			_schlag("bongo", oktave(grund / 150.0 * pow(2.0, ak[2] / 12.0)), db - 10.0)
		SATZ.HOCH:
			_schlag("bongo", oktave(grund / 150.0 * 2.0), db - 10.0)
		SATZ.SLAP:
			_schlag("slap", 1.0, db - 11.0)
		SATZ.BLOCK:
			_schlag("holzblock", oktave(grund * 2.0 / 220.0), db - 13.0)


static func oktave(p: float) -> float:
	while p > 3.2:  # zu hoch oder zu tief: Oktave verschieben statt klemmen (Klemmen gäbe einen falschen Ton)
		p *= 0.5
	while p < 0.5:
		p *= 2.0
	return p


func _schlag(snd: String, hoehe: float, db: float) -> void:
	main.play_sfx(snd, main.drum_p + Vector3(0, 0.8, 0), db, hoehe, true)


# ---------------------------------------------------------------- Radio: Bongo und Quaki hören auf den Bass

func _radio(delta: float) -> void:
	var e: float = juke.radio_bass()
	radio_mittel = lerpf(radio_mittel, e, 0.05)
	var now := Time.get_ticks_msec()
	if e > radio_mittel * 1.35 and e > 0.001 and now - radio_ms > 230:
		radio_ms = now
		radio_hand = 1 - radio_hand
		if spielt(SATZ.BONGO):  # Tonart unbekannt: feste Trommeln, keine geratenen Tonhöhen
			_schlag("bongo", 1.0 if radio_hand == 0 else 1.5, -12.0)
			hand[SATZ.BONGO * 2 + radio_hand].frei = now
		if spielt(SATZ.QUAKI):
			_klang(main.band_pl.get("frosch", []), SATZ.QUAKI, "rassel", 1.1, -14.0, 200)
			hand[SATZ.QUAKI * 2 + radio_hand].frei = now
	_zuhoeren(delta)


## Erstes Mal bei der Band: kurzer Hinweis, nach 20 s Zuhören ein Sammelbuch-Eintrag (der Host trägt ein)
func _zuhoeren(delta: float) -> void:
	if not hinweis_da and not main.meld._lernt():  # der erste Baum geht vor
		hinweis_da = true
		main.notify_local("Fritz' Band spielt!  Jeder hat seine eigene Stimme: Tiki flötet, Rosi singt, Ronny zupft den Bass, Bongo trommelt und Quaki rasselt.")
	gehoert += delta
	if gehoert > 20.0 and multiplayer.is_server():
		main.book_add("band")


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	if headless or main.band.is_empty() or not main.band.has("tk") or not nah(BILD):
		return
	var pause: bool = main.band_pause()
	var radio: bool = juke.radio_file != ""
	if not pause and juke.playing:
		_zuhoeren(delta)
	elif not pause and radio:
		_radio(delta)
	var now: int = juke.jetzt() if juke.playing else -99999
	for k in 14:
		hand[k].lauf(now)
	var p: float = juke.puls()
	var musik: bool = (juke.playing or radio) and not pause
	var nick := exp(-fposmod(p, 1.0) * 4.0) if musik else 0.0   # auf jeden Schlag kurz runter
	var wiege := sin(p * PI) if musik else 0.0
	for w in 7:
		var an: bool = juke.dran(w) if juke.playing else (w in [SATZ.BONGO, SATZ.QUAKI] or not radio)
		bereit[w] = move_toward(bereit[w], 1.0 if an and not pause and spielt(w) and main.funktionen.bandheld.stimme(w) == 0 else 0.0, delta * 3.0)
	if hart.an:   # Runde 216: bei den harten Liedern schütteln alle die Köpfe
		nick *= 3.2
	_fritz(delta, nick, wiege)
	_bongo(nick)
	_ronny(nick, wiege)
	_tiki(nick, wiege)
	_quaki(nick, wiege)
	_rosi(delta, nick, wiege)
	if main.dorf and main.dorf.fine and main.dorf.fine.visible:
		_fine(delta, nick, wiege)


func _fritz(delta: float, nick: float, wiege: float) -> void:
	if not juke.playing or main.sloth == null:
		return  # Ruhe-Bewegung macht main._animate_sloth
	var b := smoothstep(0.0, 1.0, bereit[SATZ.FRITZ])
	var h: SATZ.Hand = hand[1]
	(main.sloth.get_node("Fz/arm") as Node3D).rotation.x = lerpf(0.0, 0.03 + 0.26 * h.strich(), b)
	var ziel := clampf((hand[0].naechster(50) if hand[0].bis < 160 else hand[0].wert(50)) - 40, 0, 36) / 36.0
	greif_pos = lerpf(greif_pos, ziel, minf(1.0, delta * 14.0))
	if greif:  # am Hals entlang: hohe Töne näher am Bauch
		greif.position = Vector3(cos(0.32), -sin(0.32), 0) * 0.2 * greif_pos
	var kopf: Node3D = main.sloth.get_node("Fz/head")
	kopf.rotation = Vector3(-0.1 * nick, 0.0, wiege * (0.12 + 0.06 * b))


func _bongo(nick: float) -> void:
	var b := bereit[SATZ.BONGO]
	for k in 2:
		var h: float = hand[SATZ.BONGO * 2 + k].hoehe(140)
		var arm: Node3D = main.band.AffeArmL if k == 0 else main.band.AffeArmR
		arm.rotation = Vector3((1.42 if k == 0 else 1.22) + 0.6 * h * b, 0, 0)  # unten liegt die Hand genau auf dem Fell (setzt er aus, bleibt sie da)
	main.band.AffeKopf.rotation = Vector3(-0.14 * nick, sin(juke.puls() * 0.4) * 0.2, 0)
	main.band.AffeSchwanz.rotation.y = sin(Time.get_ticks_msec() * 0.003) * 0.5


func _ronny(nick: float, wiege: float) -> void:
	var d = main.dorf
	if d == null or d.ronny == null:
		return
	var b := bereit[SATZ.RONNY]
	var h: SATZ.Hand = hand[SATZ.RONNY * 2 + 1]
	d.ronny_arm.rotation.x = lerpf(-0.12, 0.14 - 0.2 * h.hoehe(130), b)  # zupft beim Ton, holt davor aus
	d.ronny.get_child(0).position.y = 0.3 + (0.035 * (1.0 - nick) * (0.4 + 0.6 * b) if juke.playing and spielt(SATZ.RONNY) else 0.0)  # 0.3: Baumstumpf
	d.bass_n.rotation.z = 0.32 + 0.02 * wiege * b


func _tiki(nick: float, wiege: float) -> void:
	var bd: Dictionary = main.band
	var b := smoothstep(0.0, 1.0, bereit[SATZ.TIKI])
	var h: SATZ.Hand = hand[SATZ.TIKI * 2 + 1]
	var ton := b if h.klingt() else 0.0
	var hoch := clampf((h.wert(76) - 62) / 31.0, 0.0, 1.0)
	bd.tk.position.y = 0.5 + ton * (0.02 + 0.06 * hoch)       # hohe Töne: macht sich lang
	bd.tk.rotation = Vector3(ton * 0.1 * hoch - 0.07 * nick * (1.0 - ton), 0, wiege * 0.07 if spielt(SATZ.TIKI) else 0.0)
	var finger := float(h.wert() % 3) * 0.04 if ton > 0.0 else 0.0
	var ab := -0.62 * (1.0 - b)  # setzt aus: Flügel und Flöte sinken zusammen um die Schulter-Achse
	bd.BTukanFluegelL.rotation = Vector3(ab + finger, 0, 0)
	bd.BTukanFluegelR.rotation = Vector3(ab + 0.08 - finger, 0, 0)
	bd.Floete.position = Vector3(0.16, 0.62, 0) + Basis(Vector3.RIGHT, ab) * FLOETE_AB


func _quaki(nick: float, wiege: float) -> void:
	var bd: Dictionary = main.band
	var b := bereit[SATZ.QUAKI]
	for k in 2:
		var h: SATZ.Hand = hand[SATZ.QUAKI * 2 + k]
		var weit := 0.75 if (h.naechster() if h.bis < 200 else h.wert()) == SATZ.BECKEN else 0.42
		(bd.FroschArmL if k == 0 else bd.FroschArmR).rotation.x = lerpf(0.0, -0.12 - weit * (1.0 - h.hoehe(120)), b)  # Schlag nach vorn genau auf dem Ton
	bd.fr.rotation = Vector3(-0.06 * nick, wiege * 0.12 if spielt(SATZ.QUAKI) else 0.0, 0)


func _rosi(delta: float, nick: float, wiege: float) -> void:
	var bd: Dictionary = main.band
	var h: SATZ.Hand = hand[SATZ.ROSI * 2 + 1]
	var singt: bool = h.klingt() and bereit[SATZ.ROSI] > 0.3
	var hoch := clampf((h.wert(68) - 57) / 24.0, 0.0, 1.0)
	if schnabel:  # offen, so lange der Ton dauert
		schnabel.rotation.x = lerpf(schnabel.rotation.x, -0.55 - 0.3 * hoch if singt else 0.0, minf(1.0, delta * 30.0))
	var fl := (0.35 + 0.35 * hoch) if singt else 0.0
	bd.RPWingL.rotation.z = lerpf(bd.RPWingL.rotation.z, fl, minf(1.0, delta * 10.0))
	bd.RPWingR.rotation.z = -bd.RPWingL.rotation.z
	bd.ro.rotation = Vector3((0.12 * hoch if singt else 0.0) - 0.08 * nick * (0.4 if singt else 1.0), 0, wiege * 0.09 if spielt(SATZ.ROSI) else 0.0)


## Marimba: tiefe Platten links, hohe rechts, der Schlegel trifft genau mit dem Ton
func _fine(delta: float, nick: float, wiege: float) -> void:
	var d = main.dorf
	var b := bereit[SATZ.FINE]
	for k in 2:
		var h: SATZ.Hand = hand[SATZ.FINE * 2 + k]
		var n := h.naechster(68 + k * 8) if h.bis < 260 or h.seit > 120 else h.wert()
		var x := clampf((n - 73) / 18.0, -1.0, 1.0) * 0.55
		var arm: MeshInstance3D = d.schlegel[k]
		var dx: float = x / d.fine_fz.scale.x - (0.2 if k == 1 else -0.2)
		var gier: float = -asin(clampf(dx / d.FINE_ARM, -0.8, 0.8))
		arm.rotation.y = lerpf(arm.rotation.y, gier * b, minf(1.0, delta * 22.0))
		arm.rotation.x = lerpf(0.06, 0.32 * h.hoehe(130), b)
	(d.fine_fz.get_node("FineKopf") as Node3D).rotation = Vector3(-0.1 * nick, 0, wiege * 0.14)


# ---------------------------------------------------------------- Prüfen (main --selftest)

static func _midi(spuren: Array, div := 480) -> PackedByteArray:
	var b := PackedByteArray([77, 84, 104, 100, 0, 0, 0, 6, 0, 1, 0, spuren.size(), div >> 8, div & 255])
	for s in spuren:
		var e := PackedByteArray(s)
		e.append_array([0, 255, 47, 0])
		b.append_array([77, 84, 114, 107, 0, 0, e.size() >> 8, e.size() & 255])
		b.append_array(e)
	return b


## Kleine Datei mit fünf Kanälen: Schlagzeug, Bass, Gitarre (überlappende Akkorde), Flöte, Chor. 8 Takte C G Am F, ab Takt 5 doppelt so schnell
static func probe_lied() -> PackedByteArray:
	var ak := [[48, 52, 55], [43, 47, 50], [45, 48, 52], [41, 45, 48]]
	var takt := [0, 255, 88, 4, 4, 2, 24, 8, 0, 255, 81, 3, 7, 161, 32, 0xBC, 0x00, 255, 81, 3, 3, 208, 144]  # nach 7680 Ticks: 250 ms pro Viertel
	var trommel := []
	var bass := [0, 0xC1, 33]
	var git := [0, 0xC2, 25]
	var fl := [0, 0xC3, 73]
	var chor := [0, 0xC4, 52]
	for k in 8:
		var a: Array = ak[k % 4]
		for s in 4:
			trommel.append_array([0, 0x99, 36 if s % 2 == 0 else 38, 100, 0, 0x99, 42, 70, 0x83, 0x60, 0x89, 42, 0])
			fl.append_array([0, 0x93, a[s % 3] + 24, 100, 0x83, 0x20, 0x83, a[s % 3] + 24, 0, 0x40, 0x83, 1, 0])
		bass.append_array([0, 0x91, a[0] - 12, 90, 0x8E, 0x00, 0x91, a[0] - 12, 0, 0x81, 0x00, 0x81, 1, 0])
		git.append_array([0, 0x92, a[0] + 12, 80, 0, a[1] + 12, 80, 0, a[2] + 12, 80, 0x8F, 0x00, a[0] + 12, 0, 0, a[1] + 12, 0, 0, a[2] + 12, 0])
		if k == 5:
			chor.append_array([0, 0x94, a[0] + 12, 90, 0x8F, 0x00, 0x84, a[0] + 12, 0])
		else:
			chor.append_array([0x8F, 0x00, 0xB4, 10, 64])
	return _midi([takt, trommel, bass, git, fl, chor])


static func selbsttest() -> Array:
	var f: Array = HART.selbsttest()
	var roh := probe_lied()
	var data := SATZ.lesen(roh)
	var l := SATZ.satz(data)
	var je := {}
	for i in l.ev.size() / 5:
		je[l.ev[i * 5 + 1]] = je.get(l.ev[i * 5 + 1], []) + [[l.ev[i * 5], l.ev[i * 5 + 2], l.ev[i * 5 + 3], l.ev[i * 5 + 4]]]
	var soll := {SATZ.FRITZ: 24, SATZ.RONNY: 8, SATZ.TIKI: 32, SATZ.ROSI: 1, SATZ.BONGO: 32, SATZ.QUAKI: 32}
	for w in soll:
		var echt: int = je.get(w, []).filter(func(n): return n[3] & SATZ.ECHT).size()
		if echt != soll[w] or je[w].size() != echt:
			f.append("band-rolle %s %d statt %d" % [SATZ.WER[w], echt, soll[w]])
	if not f.is_empty():
		return f
	var grund := [0, 7, 9, 5]
	for k in 8:
		var bn: Array = je[SATZ.RONNY][k]
		if bn[1] % 12 != grund[k % 4] or l.akk[k * 12] != grund[k % 4] or bn[0] != (k * 2000 if k < 4 else 8000 + (k - 4) * 1000):
			f.append("band-bass Takt %d: %s Akkord %d" % [k, bn, l.akk[k * 12]])
	if je[SATZ.FRITZ][0][2] < 1900:  # Akkord klingt den ganzen Takt, obwohl andere Töne dazwischen anfangen und aufhören
		f.append("band-dauer %s" % str(je[SATZ.FRITZ][0]))
	if je[SATZ.TIKI].any(func(n): return n[3] & SATZ.LEAD == 0) or l.mel.size() != 64:
		f.append("band-melodie %d" % l.mel.size())
	if SATZ.auspacken(SATZ.packen(data)) != data:
		f.append("band-packen")
	# kaputte Dateien: jede Länge abgeschnitten, Bytes verdreht. Darf nichts tun außer schnell fertig werden
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 60:
		var kaputt := roh.slice(0, 20 + k * 11) if k % 2 == 0 else roh.duplicate()
		if k % 2 == 1:
			for x in 12:
				kaputt[rng.randi_range(8, kaputt.size() - 1)] = rng.randi_range(0, 255)
		SATZ.satz(SATZ.lesen(kaputt))
	SATZ.auspacken(PackedByteArray([1, 2, 3, 4]))
	SATZ.satz(PackedInt32Array([5, -100, 3, 1 << 30, 1 << 29, -5, 70, 900001, 99999999, 300, 2]))
	if not SATZ.lesen(PackedByteArray()).is_empty() or Time.get_ticks_msec() - t0 > 6000:
		f.append("band-kaputt %d ms" % (Time.get_ticks_msec() - t0))
	# nur eine Melodie: Begleitung aus Tönen des Akkords, jeder Musiker hat etwas zu tun
	var J = load("res://jukebox.gd")
	for s in J.SONGS:
		f.append_array(_pruefe_satz(str(s.t), SATZ.satz(J.text_notes(s.n, s.bpm))))
	return f


## Jede ergänzte Begleit-Note muss im Akkord des Schlags liegen, niemand darf leer ausgehen
static func _pruefe_satz(name: String, l: Dictionary) -> Array:
	var f := []
	var je := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
	var falsch := 0
	for i in l.ev.size() / 5:
		var w: int = l.ev[i * 5 + 1]
		je[w] += 1
		if w in [SATZ.FRITZ, SATZ.RONNY, SATZ.FINE] and l.ev[i * 5 + 4] & SATZ.ECHT == 0:
			var a: int = SATZ.schlag_nr(l.schlag, l.ev[i * 5]) * 3
			if not posmod(l.ev[i * 5 + 2] - l.akk[a], 12) in [0, l.akk[a + 1], l.akk[a + 2]]:
				falsch += 1
	if falsch > 0 or 0 in je:
		f.append("band-satz %s: %d falsch, Noten %s" % [name, falsch, str(je)])
	return f


## --liedcheck: jede Datei der Bibliothek durch den Satz, Noten je Musiker
static func liedcheck() -> void:
	var fehler := []
	for d in DirAccess.get_files_at("res://lieder"):
		if not d.ends_with(".mid"):
			continue
		var l := SATZ.satz(SATZ.lesen(FileAccess.get_file_as_bytes("res://lieder/" + d)))
		var je := {}
		for i in l.ev.size() / 5:
			var k: String = SATZ.WER[l.ev[i * 5 + 1]]
			je[k] = int(je.get(k, 0)) + 1
		print("LIED %-38s %3d s  %s" % [d, l.ende / 1000, str(je)])
		fehler.append_array(_pruefe_satz(d, l))
	print("LIEDCHECK ", "OK" if fehler.is_empty() else "FEHLER " + str(fehler))
