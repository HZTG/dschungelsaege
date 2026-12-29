extends Node
## Update 184: Mit der Band spielen. Wer sich auf den Platz vor der Bühne stellt, sucht ein Instrument aus und bekommt eine Notenbahn aus Holz
## (bandbahn.gd). Die Noten kommen aus der echten Stimme dieses Musikers im laufenden Lied (bandnoten.gd). Treffer: die Stimme ist voll da,
## daneben: sie setzt kurz aus. Bis zu fünf Leute gleichzeitig, jeder mit eigenem Instrument.
## Der Host vergibt die Plätze (stand) und lässt Lieder spielen, solange jemand mitspielt. Was einer trifft, sagt er den anderen selbst (tat).
## Gemerkt: main.prog.bandheld {Lied: [[Name, Sterne, Punkte, Instrument], ...]}, die Besten vorn. Auf der Holztafel stehen fünf je Lied, das Band-Buch braucht alle.

const SATZ := preload("res://bandsatz.gd")
const BN := preload("res://bandnoten.gd")
const BAHN := preload("res://bandbahn.gd")
const ZAUBER := preload("res://bandzauber.gd")
const ANZEIGE := preload("res://bandheld_bild.gd")
const PLATZ := AABB(Vector3(-0.8, 0, -0.3), Vector3(1.6, 2.6, 0.6))
## Musiker aus bandsatz.gd -> [Instrument, Bild, wer es sonst spielt]
const INSTR := {SATZ.FRITZ: ["Gitarre", "item_gitarre", "Fritz"], SATZ.RONNY: ["Bass", "mu_geige", "Ronny"], SATZ.BONGO: ["Trommeln", "mu_trommel", "Bongo"],
	SATZ.FINE: ["Marimba", "mu_trichter", "Fine"], SATZ.TIKI: ["Flöte", "mu_floete", "Tiki"]}
const INSTR_DAZU := {10: ["Pauke", "mu_trommel", "Dudo"], 11: ["Kleine Flöte", "mu_floete", "Ivo"], 12: ["Gesang", "mw_herz", "Hanni"], 13: ["Banjo", "mu_banjo", "Olli"], 14: ["Glöckchen", "bm_frieda", "Frieda"], 15: ["Tuba", "mu_tuba", "Basti"]}  # Update 198
## Spieler-Ende der Bahnen, vom Feuer aus: drei nebeneinander, zwei an den Seiten. Alle zeigen zur Band
const INSTR_216 := {16: ["Singende Säge", "bi_saege", ""], 17: ["Taktstock", "bi_taktaxt", ""]}   # Runde 216 (bandmehr.gd)
const SPUR := [Vector3(-9.0, 0, 0), Vector3(-7.3, 0, 3.1), Vector3(-7.3, 0, -3.1), Vector3(-1.4, 0, 6.4), Vector3(-1.4, 0, -5.9)]
const TOUR := [Vector3(-4.6, 0, 0), Vector3(-3.0, 0, 3.1), Vector3(-3.0, 0, -3.1), Vector3(-0.8, 0, 6.4), Vector3(-0.8, 0, -5.9)]
const BAND_X := 5.7
const STEHT := Vector3(-1.4, 0, -0.6)       # Spieler neben seiner Bahn
const KAMERA := Vector3(0, 2.1, 1.35)
const BLICK := Vector3(0, 0.75, -2.6)
const TASTE := {KEY_D: 0, KEY_F: 1, KEY_J: 2, KEY_K: 3, KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_LEFT: 0, KEY_DOWN: 1, KEY_UP: 2, KEY_RIGHT: 3}
const PAD := {JOY_BUTTON_X: 0, JOY_BUTTON_A: 1, JOY_BUTTON_B: 2, JOY_BUTTON_Y: 3, JOY_BUTTON_DPAD_LEFT: 0, JOY_BUTTON_DPAD_DOWN: 1, JOY_BUTTON_DPAD_UP: 2, JOY_BUTTON_DPAD_RIGHT: 3}
const VORLAUF := 2300       # so viel später fängt ein Lied an, wenn jemand an der Bahn steht (ms)
const PAUSE_S := 7.0        # zwischen zwei Liedern
const UEBEN_MAX := 60.0
const BESTE := 5            # so viele stehen auf der Tafel
const MERKEN := 40         # so viele Namen je Lied werden gemerkt: jeder behält seine Sterne im Band-Buch
const MAX_LIEDER := 80
const TAFEL := Vector3(-10.9, 0, -2.3)     # Holztafel mit den Besten, neben den Bahnen
enum {PERFEKT, GUT, DANEBEN, HARZ, LOS, SCHIEF, FREI}
const SCHIEF_MS := 330        # Runde 215: öfter quietscht es nicht, auch wenn jemand auf die Tasten haut

var main: Node
var fk: Node
var node: Node3D = null      # kein eigener Platz im Camp: gehört zur Bühne
var headless := DisplayServer.get_name() == "headless"
var wer := {}                # Spieler-Nummer -> [Musiker, Spur, Stufe, ab ms]
var pkt := {}                # Spieler-Nummer -> [Punkte, Serie] im laufenden Lied
var bahnen := {}             # Spieler-Nummer -> {n: Bahn, l: Lauf, key: Lied, fertig}
var spiele := false          # ich stehe an einer Bahn
var aus_t := 0.0
var ruhe := preload("res://bandruhe.gd").new()  # Runde 208: beim Spielen gehört der Rechner der Band
var frei: Node               # Runde 215: ein paar Takte spielen, was man will (bandfrei.gd)
var zauber: Node             # Runde 207: goldene Stellen zusammen treffen (bandzauber.gd)
var cam: Camera3D
var ebene: CanvasLayer
var anzeige: Control
var blende: ColorRect        # Runde 209: kurz dunkel, dann steht man im Konzertsaal
var war_oben := false
var war_ego := false
var ueb: RefCounted = null   # Üben vor dem ersten Lied
var ueb_t := 0.0
var ueb_freund := ""         # der Erste übt noch, ich übe nur mit
var fest_bis := 0
var schief_ms := 0
var wahl := -1               # Lied im Fenster, -1 = was gerade läuft
var fenster := "platz"
var tafel: Node3D
var tafel_text: Label3D
var acc := 0.0
var zaehl_i := 0
var bild_t := -1.0           # nur für Bilder: Zeit steht
# Host
var pause_t := 0.0
var uebt := 0
var uebt_t := 0.0
var naechstes := -1
var gezaehlt := {}
var lied_da := ["", 0]
var zupf_lied := [-1, 0, 0]  # Host: Lied, Beginn, Ende (ms). Das zupft Fritz gerade von selbst
var frag_t := 4.0            # Gast: so lange nach dem Laden fragt er einmal nach, wo das Lied gerade ist


# ---------------------------------------------------------------- Lage

func bauen() -> void:
	main.juke.los_gehts.connect(_lied_beginnt)
	ruhe.main = main
	zauber = ZAUBER.new()
	zauber.name = "Zauber"
	zauber.main = main
	zauber.fk = fk
	zauber.b = self
	add_child(zauber)
	frei = preload("res://bandfrei.gd").new()
	frei.name = "Frei"
	frei.main = main
	frei.fk = fk
	frei.b = self
	add_child(frei)


func ort(spur: int) -> Transform3D:
	var a: Transform3D = main.dorf.anker_xf()
	var von: Vector3 = (SPUR if main.dorf.daheim() else TOUR)[spur]
	var r: Vector3 = a.basis * (Vector3(BAND_X, 0, 0) - von)
	var wo: Vector3 = a * von
	wo.y = main._ground_y(wo, main.FIRE_POS.y)
	return Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)), wo)


## Update 198: was man hier spielen kann: die Band, wer aus dem Wald dazugekommen ist, und die selbst gebauten Instrumente der Klangwerkstatt
func instrumente() -> Dictionary:
	var out := INSTR.duplicate()
	for w in INSTR_DAZU:
		if fk.bandsuche.dabei(w - BN.DAZU):
			out[w] = INSTR_DAZU[w]
	out.merge(INSTR_216)
	for z in fk.klangholz.habe():
		out[BN.HOLZ + z] = [fk.klangholz.titel(fk.klangholz.AB + z), fk.klangholz.bild(fk.klangholz.AB + z), ""]
	return out


## Steht dieser Punkt in einer besetzten Bahn oder ihrem Spieler im Bild? (Tänzer und Zuschauer machen dort Platz)
func im_weg(p: Vector3) -> bool:
	for s in bahnen:
		var o: Vector3 = (bahnen[s].n as Node3D).global_transform.affine_inverse() * p
		if absf(o.x) < 1.7 and o.z > -5.8 and o.z < 2.6:
			return true
	return fk.bandshow.im_weg(p)


## bandspiel.gd: 0 = der Musiker spielt selbst, 1 = ein Spieler trifft, 2 = ein Spieler hat danebengegriffen
func stimme(w: int) -> int:
	for s in wer:
		if wer[s][0] == w:
			var l: RefCounted = bahnen[s].l if bahnen.has(s) else null
			return 0 if l == null or l.noten.is_empty() else (1 if l.voll and frei.welche(zeit()) < 0 else 2)
	return 0


func serie() -> int:
	var b = bahnen.get(main._my_id())
	return b.l.serie if spiele and b and b.l else 0


func springt() -> bool:
	return Time.get_ticks_msec() < fest_bis


## Zeit im Lied, wie man es hört
func zeit() -> float:
	if bild_t >= 0.0:
		return bild_t
	return main.juke.jetzt() - AudioServer.get_output_latency() * 1000.0


## Zeit für die eigenen Finger: dazu, was der Takt-Test in den Einstellungen gemessen hat
func meine_zeit() -> float:
	return ueb_t if ueb else zeit() - (float(main.cfg.get("band_versatz", 0.0)) if bild_t < 0.0 else 0.0)


# ---------------------------------------------------------------- Lieder

const FEST := 29                # so viele Lieder kann die Band von Anfang an

const ALT := 10                 # so viele eigene Lieder hatte sie vor Update 215


func lieder() -> Array:
	var out := []
	for s in main.juke.SONGS:
		out.append(str(s.t))
	for l in fk.karaoke.LIEDER:
		out.append(str(l.t))
	for z in fk.waldlieder.gebracht():  # Update 198: Lieder aus dem Wald
		out.append(fk.waldlieder.titel(z))
	return out


## Jedes Lied hat sein eigenes Bild (art/liedbilder196.py), Lieder aus eigenen Dateien bekommen eins der Instrumente
func lied_bild(t: String) -> String:
	var z: int = fk.waldlieder.nummer(t)
	if z >= 0:
		return "lied_w%d" % z
	var i := lieder().find(t)
	var neu: int = main.juke.SONGS.size() - ALT    # Runde 215: die neuen stehen in der Liste zwischen den alten und dem Karaoke
	if i >= ALT:
		return "lied_n%d" % (i - ALT) if i < ALT + neu else "lied_%d" % (i - neu)
	return "lied_%d" % i if i >= 0 else ["mu_banjo", "mu_akkordeon", "mu_geige", "mu_floete", "mu_trommel", "mu_trichter"][absi(t.hash()) % 6]


func _noten(i: int) -> PackedInt32Array:
	if i >= FEST:
		return fk.waldlieder.noten(fk.waldlieder.gebracht()[i - FEST])
	var n: int = main.juke.SONGS.size()
	return main.juke.text_notes(main.juke.SONGS[i].n, main.juke.SONGS[i].bpm) if i < n else fk.karaoke.als_lied(i - n)


## Ein Lied, das bald dran ist (main._start_next_song): spielt jemand mit, hat es mehr Strophen
func fuer_lied(n: PackedInt32Array) -> PackedInt32Array:
	return n if wer.is_empty() else BN.laenger(n)


## Bestimmt gerade jemand anderes, was gespielt wird?
func fremd() -> bool:
	return fk.bandzugabe.laeuft() or fk.bandsprung.laeuft() or fk.bandmehr.frage.an or fk.konzert.phase != "" or fk.karaoke.phase != "" or fk.bandtour.unterwegs()


func _spiel_lied(i: int, s := 1) -> void:
	var l := lieder()
	if i < 0 or i >= l.size():
		i = fk.bandwahl.zufall()
	main.play_song_z.rpc(l[i], SATZ.packen(BN.laenger(_noten(i))), main._pname(s), 0)


func _lied_beginnt() -> void:
	pkt.clear()
	zauber.neu()
	zaehl_i = 0
	if main.juke.auto:
		return
	lied_da = [main.juke.title, main.juke.start_ms]
	if ueb:
		_ueben_aus()


## Ein Lied fängt von vorn an: alle spielen ganz mit. Aus jukebox.play, nicht erst aus los_gehts: der Satz ist auf jedem Rechner verschieden
## schnell fertig, und wer dazwischen einsteigt, hätte sonst nicht überall dieselben Noten
func neues_lied() -> void:
	for s in wer:
		wer[s][3] = 0


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_platz(instr: int, stufe: int, lied: int, ueben: bool) -> void:
	if multiplayer.is_server():
		platz_geben(main._sender(), instr, stufe, lied, ueben)


func platz_geben(s: int, instr: int, stufe: int, lied: int, ueben: bool) -> bool:
	var p = main._player(s)
	if wer.has(s) or not instrumente().has(instr) or p == null or main._flat(p.global_position).distance_to(main._flat(main.dorf.spot_pos())) > 14.0:
		return false
	if main.band_pause():
		main._tell(s, "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder.")
		return false
	if wer.values().any(func(v): return v[0] == instr):
		main._tell(s, "Dieses Instrument spielt schon jemand. Nimm ein anderes.")
		return false
	var spur := -1
	for k in SPUR.size():
		if spur < 0 and not wer.values().any(func(v): return v[1] == k):
			spur = k
	if spur < 0:
		main._tell(s, "Vor der Bühne ist gerade alles voll.")
		return false
	var juke = main.juke
	var laeuft: bool = juke.playing and not juke.auto
	var frei: bool = wer.is_empty() and not fremd()
	var neu := wer.duplicate(true)
	var kurz: bool = laeuft and BN.laenger(juke.daten).size() != juke.daten.size()
	var von_vorn := frei and (lied >= 0 or not laeuft or kurz or ueben)
	neu[s] = [instr, spur, clampi(stufe, 0, BN.STUFEN - 1), maxi(0, juke.jetzt()) + 2500 if laeuft and not von_vorn and juke.jetzt() > -1000 else 0]
	var titel: String = juke.title if laeuft and lied < 0 else ""
	var daten: PackedInt32Array = juke.daten
	stand.rpc(neu)
	if uebt != 0 and uebt != s:  # der Erste übt noch: der Nächste übt so lange mit
		ueben_los.rpc_id(s, main._pname(uebt))
	if not von_vorn:
		return true
	naechstes = lied
	if ueben:
		uebt = s
		uebt_t = 0.0
		if laeuft:
			main.stop_song.rpc()
		ueben_los.rpc_id(s)
	elif titel != "":  # dasselbe Lied noch einmal ganz, mit mehr Strophen
		main.play_song_z.rpc(titel, SATZ.packen(BN.laenger(daten)), main.song_by, 0)
	else:
		_spiel_lied(lied, s)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_geuebt() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and uebt != 0 and uebt != s and wer.has(s):
		ueben_los.rpc_id(s, main._pname(uebt))
	elif multiplayer.is_server() and uebt == s:
		uebt = 0
		if not fremd() and not (main.juke.playing and not main.juke.auto):
			_spiel_lied(naechstes, main._sender())


@rpc("any_peer", "call_local", "reliable")
func req_weg() -> void:
	if multiplayer.is_server():
		weg(main._sender())


func weg(s: int) -> void:
	if not wer.has(s):
		return
	var neu := wer.duplicate(true)
	neu.erase(s)
	if uebt == s:
		uebt = 0
	stand.rpc(neu)
	zauber.einer_weniger()
	if neu.is_empty() and not main.juke.playing:
		main._start_next_song()


@rpc("any_peer", "call_local", "reliable")
func req_stufe(st: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and wer.has(s):
		var neu := wer.duplicate(true)
		neu[s][2] = clampi(st, 0, BN.STUFEN - 1)
		stand.rpc(neu)


func _host(delta: float) -> void:
	if wer.is_empty():
		pause_t = 0.0
		return
	for s in wer.keys():
		if main._player(s) == null or main.band_pause():
			weg(s)
	if uebt != 0:
		uebt_t += delta
		if uebt_t < UEBEN_MAX:
			return
		uebt = 0
	if fremd() or main.juke.playing:
		pause_t = 0.0
		return
	pause_t += delta
	if pause_t > fk.bandwahl.frist():
		pause_t = 0.0
		weiter()


## Das Nächste: erst Fritz' Wunschliste, dann ein Gast vom Wunsch-Abend, sonst eine Überraschung
func weiter(s := 1) -> void:
	if main.song_queue.is_empty():
		_spiel_lied(fk.wunschabend.als_naechstes(), s)
	else:
		main._start_next_song()


func fuer_neue(id: int) -> void:
	if not wer.is_empty():
		stand.rpc_id(id, wer)
		zauber.fuer_neue(id)


@rpc("any_peer", "call_local", "reliable")
func req_ergebnis(treffer: int, n: int, beste: int, punkte: int, ganz: bool) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and wer.has(s) and gezaehlt.get(s, -1) != lied_da[1]:
		gezaehlt[s] = lied_da[1]
		ergebnis(s, str(lied_da[0]), wer[s][0], treffer, n, beste, punkte, ganz)


## Wer spielt gerade wirklich mit? Dem nimmt niemand mit Pause, Konzert, Tour oder Karaoke das Lied weg. "" = keiner
## Wer nur dasteht und seit 8 Sekunden noch nichts getroffen hat, hält keinen auf
func mitten_drin() -> String:
	if fk.bandmehr.frage.an:
		return "Gerade läuft Frage und Antwort. Warte noch kurz, bis es zu Ende ist."
	for s in wer:
		if main._player(s) and main.juke.playing and not main.juke.auto and not fremd() and (main.juke.jetzt() < 8000 or int(pkt.get(s, [0])[0]) > 0):
			return "Gerade spielt %s ein Lied mit der Band. Warte noch kurz, bis es zu Ende ist." % main._pname(s)
	return ""


## Host: ein Lied ist gespielt. Lohn wie immer (dorf.gd), dazu die Bestenliste, wenn es das ganze Lied war
func ergebnis(s: int, titel: String, instr: int, treffer: int, n: int, beste: int, punkte: int, ganz: bool) -> void:
	if n < 8 or treffer < 0 or treffer > n or titel == "":
		return
	main.dorf.lohn(s, treffer, n, beste)
	fk.bandkampf.dazu(s, treffer, n, beste)
	fk.bandzugabe.fertig(s, float(treffer) / n, ganz)   # Runde 219
	fk.bandmanager.fertig(float(treffer) / n, ganz)
	fk.bandzettel.fertig(s, titel, float(treffer) / n)
	fk.bandhut.trinkgeld(s, titel, treffer, n, ganz, wer.size(), int(wer[s][2]) if wer.has(s) else 0)
	fk.wunschabend.gespielt(s, titel, treffer, n, ganz)
	if not ganz or treffer * 2 < n:
		return
	fk.campleute.ohrwurm_neu(titel)
	fk.goldplatten.gespielt(s, titel, treffer, n)
	fk.erfahrung.geben(s, "lied")
	main.prog["bandlieder"] = int(main.prog.get("bandlieder", 0)) + 1  # zählt für das Ziel für heute (rueckkehr.gd)
	var alle: Dictionary = main.prog.get("bandheld", {}).duplicate(true)
	if not alle.has(titel) and alle.size() >= MAX_LIEDER:
		alle.erase(alle.keys()[0])
	var l: Array = alle.get(titel, [])
	var nm: String = main._pname(s)
	var alt: Array = l.filter(func(e): return e[0] == nm)
	var st: int = BN.Lauf.sterne_fuer(float(treffer) / n)
	if not alt.is_empty() and int(alt[0][2]) >= punkte:  # Runde 208: mehr Sterne zählen auch, wenn ein anderes Instrument weniger Punkte gibt
		if int(alt[0][1]) >= st:
			return
		punkte = int(alt[0][2])
		instr = int(alt[0][3])
	var vorn: bool = l.is_empty() or int(l[0][2]) < punkte
	l = l.filter(func(e): return e[0] != nm)
	# mehr Scheiben geben mehr Punkte, aber oft weniger Sterne: verdiente Sterne bleiben
	l.append([nm, maxi(st, int(alt[0][1]) if not alt.is_empty() else 0), clampi(punkte, 0, 9999999), instr])
	l.sort_custom(func(a, b): return int(a[2]) > int(b[2]))
	alle[titel] = l.slice(0, MERKEN)
	main.prog["bandheld"] = alle
	main.sync_prog.rpc(main.prog)
	if vorn:
		main._send_team(0, "%s steht bei \"%s\" jetzt ganz oben auf der Tafel an der Bühne!" % [nm, titel])


## Runde 208: die Welt stand still (Esc-Fenster, Anruf am Handy). Das Lied geht da weiter, wo es war
func verschieben(ms: int) -> void:
	var alt: int = main.juke.start_ms
	main.juke.start_ms += ms
	if zauber.key == alt:
		zauber.key += ms
	if lied_da[1] == alt:
		lied_da[1] += ms
	if fk.banddschungel.host_key == alt:
		fk.banddschungel.host_key += ms
	for d in [gezaehlt, fk.gitarre.gezaehlt]:
		for k in d:
			if d[k] == alt:
				d[k] += ms
	for b in bahnen.values():
		if b.key == alt:
			b.key += ms
	for d in fk.gitarre.spieler.values():
		d.start += ms
	zupf_lied[1] += ms
	zupf_lied[2] += ms


## Das Laden dauert, so lange lag das Lied beim Neuen zurück: einmal nachfragen und gleichziehen
@rpc("any_peer", "call_remote", "reliable")
func req_takt() -> void:
	if not multiplayer.is_server():
		return
	zauber.fuer_neue(multiplayer.get_remote_sender_id())   # beim Laden fing das Lied für ihn erst nach dem Zählen an
	if main.juke.playing and not main.juke.auto:
		takt.rpc_id(multiplayer.get_remote_sender_id(), main.juke.title, main.juke.jetzt())
	elif zupf_lied[0] >= 0:
		takt.rpc_id(multiplayer.get_remote_sender_id(), main.juke.SONGS[zupf_lied[0]].t, Time.get_ticks_msec() - int(zupf_lied[1]))


@rpc("authority", "call_remote", "reliable")
func takt(titel: String, ms: int) -> void:
	if main.juke.playing and main.juke.title == titel and absi(main.juke.jetzt() - ms) > 150:
		verschieben(main.juke.jetzt() - ms)  # mitsamt der eigenen Bahn: sonst finge sie mitten im Lied neu an


## Handy wieder da: das Lied lief bei den anderen weiter, die eigene Uhr blieb vielleicht stehen
func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_RESUMED and main and main.in_game and not multiplayer.is_server():
		frag_t = 1.0


## Fritz zupft von selbst, sobald jemand in der Nähe ist. Der Host sagt, was: dann hören alle, die bei ihm stehen, dasselbe Lied
@rpc("any_peer", "call_local", "reliable")
func req_zupf() -> void:
	if multiplayer.is_server():
		var z := zupf_wahl(Time.get_ticks_msec())
		zupf.rpc_id(main._sender(), z[0], z[1])


## [Lied, so viele ms läuft es schon]
func zupf_wahl(jetzt: int) -> Array:
	if jetzt >= int(zupf_lied[2]):
		var i: int = randi() % main.juke.SONGS.size()
		var n := _noten(i)
		var ende := 0
		for k in n.size() / 3:
			ende = maxi(ende, n[k * 3 + 1] + n[k * 3 + 2])
		zupf_lied = [i, jetzt + 1200, jetzt + 1200 + ende]
	return [zupf_lied[0], jetzt - int(zupf_lied[1])]


@rpc("authority", "call_local", "reliable")
func zupf(i: int, ab: int) -> void:
	if not main.juke.playing and wer.is_empty():
		main.juke.play(main.juke.SONGS[i].t, _noten(i), true, ab)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stand(neu: Dictionary) -> void:
	wer = neu
	var ich: int = main._my_id()
	for s in bahnen.keys():
		if not wer.has(s) or wer[s][1] != bahnen[s].spur:
			if s == ich and bahnen[s].l and not bahnen[s].fertig and bahnen[s].l.treffer >= 8:
				main.notify_local("Du hast mitten im Lied aufgehört. Sterne und Trinkgeld gibt es, wenn du bis zum Ende spielst.")
			bahnen[s].n.queue_free()
			bahnen.erase(s)
			pkt.erase(s)
	if wer.is_empty() or headless:
		if spiele and not headless:
			_aufhoeren()
		return
	if main.juke.playing and main.juke.auto:
		main.juke.stop()  # Fritz zupft nicht vor sich hin, wenn gleich ein Lied kommt
	if wer.has(ich) != spiele:
		if spiele:
			_aufhoeren()
		else:
			_anfangen()


## Was ein Spieler gerade getan hat. Seine Bahn, seine Stimme und seine Punkte stimmen damit bei allen
@rpc("any_peer", "call_remote", "reliable")
func tat(was: int, i: int, punkte: int, reihe: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if not wer.has(s):
		return
	pkt[s] = [punkte, reihe]
	if was == HARZ:
		fest(s)
	var l: RefCounted = bahnen[s].l if bahnen.has(s) else null
	if l == null:
		return
	if was == FREI:
		if i < 0:
			frei.gefeiert(s, i == -2)
		elif i < 512:
			frei.klingt(s, i % 4, i / 4)
	if was == SCHIEF or was == DANEBEN and l.voll:
		schief(s)
	l.punkte = punkte
	l.serie = reihe
	match was:
		PERFEKT, GUT:
			if i < 0 or i >= l.noten.size():
				return
			var e: Array = l.noten[i]
			var stumm: bool = not l.voll
			l.st[i] = 1
			l.voll = true
			if e[2] > 0:
				l.haelt[e[1]] = i
			_getroffen(s, e, was == PERFEKT, stumm)
		DANEBEN:
			l.voll = false
		HARZ:
			l.harz_bis = zeit() + l.HARZ_MS
		LOS:
			l.haelt.clear()


## Harz gezündet: Funken über der Bühne, alle springen
func fest(s: int) -> void:
	fest_bis = Time.get_ticks_msec() + int(BN.Lauf.HARZ_MS)
	fk.bandduell.harz(s)
	if headless:
		return
	var a: Transform3D = main.dorf.anker_xf()
	for z in [-3.5, 0.0, 3.5]:
		main.confetti_at(a * Vector3(6.6, 2.6, z))
	main.play_sfx("klatsch", a.origin, 0.0)
	if bahnen.has(s):
		main.chips(bahnen[s].n.global_position + Vector3(0, 1.3, 0), BAHN.GOLD, 40)


func _getroffen(s: int, e: Array, genau: bool, stumm: bool) -> void:
	var n: Node3D = bahnen[s].n
	if e[3]:
		zauber.gold_bis[s] = Time.get_ticks_msec() + 900
	n.treffer(e[1], genau, e[3])
	fk.bandshow.getroffen(s, e[5])
	fk.bandmehr.getroffen(s, e[1])
	if e[4] >= 0:
		n.treffer(e[4], genau, e[3])
	if wer[s][0] >= BN.DAZU:  # Update 198: in der Band spielt das sonst niemand, der Ton kommt immer vom Finger
		_eigener_ton(wer[s][0], e, n.global_position + Vector3(0, 1.0, 0))
		return
	var allein: bool = ueb != null and s == main._my_id()
	if main.bandspiel and (allein or e[7] or stumm and e[0] <= main.juke.jetzt()):  # die Band hat an dieser Stelle nichts gespielt: der Ton kommt vom Finger
		var w: int = wer[s][0]
		var ton: int = [SATZ.CONGA, SATZ.TIEF, SATZ.MITTE, SATZ.HOCH][e[1]] if w == SATZ.BONGO and e[7] else e[5]
		main.bandspiel.klang_von(w, ton, e[6], 100 | SATZ.LEAD, 3.0)


## Runde 215: daneben. Das Instrument spielt einen Halbton zu hoch, dazu ein lustiger schiefer Klang, und das Publikum hält sich die Ohren zu
func schief(s: int) -> bool:
	var jetzt := Time.get_ticks_msec()
	if jetzt < schief_ms or not wer.has(s) or not bahnen.has(s):
		return false
	schief_ms = jetzt + SCHIEF_MS
	fk.banddschungel.ohren_zu()
	fk.bandshow.daneben()
	var w: int = wer[s][0]
	var wo: Vector3 = bahnen[s].n.global_position + Vector3(0, 1, 0)
	var l: RefCounted = bahnen[s].l
	var ich: bool = s == main._my_id()
	if l and not l.noten.is_empty() and not w in [SATZ.BONGO, BN.DAZU]:
		var n: int = l.noten[clampi(l.i0, 0, l.noten.size() - 1)][5] + 1
		if w >= BN.DAZU:
			_eigener_ton(w, [0, 0, 0, false, -1, n, 260], wo)
		elif main.bandspiel:
			main.bandspiel.klang_von(w, n, 260, 90 | SATZ.LEAD, 1.0)
	main.play_sfx("schief", null if ich else wo, -9.0 if ich else -14.0, randf_range(0.85, 1.2))
	return true


func _eigener_ton(w: int, e: Array, wo: Vector3) -> void:
	if w >= BN.HOLZ:
		fk.campmusik.klinge(fk.klangholz.AB + w - BN.HOLZ, e[5], wo, -2.0, clampi(e[6], 200, 2000))
	elif INSTR_216.has(w):
		fk.bandmehr.ton(w, e[1], e[5], e[6], wo)
	else:
		fk.bandsuche._ton(w - BN.DAZU, (0 if e[1] < 2 else 1) if w == BN.DAZU else e[5], wo, -4.0, e[6])


# ---------------------------------------------------------------- Ich spiele

func _anfangen() -> void:
	var lp = main.local_player
	if lp == null:
		return
	spiele = true
	main.open_overlay("")
	main.dorf.modus = "spielen"
	war_oben = lp.mob
	if war_oben:
		lp.sicht_oben(false)
	war_ego = lp.first_person
	if war_ego:
		lp.toggle_view()
	var xf := ort(wer[main._my_id()][1])
	lp.global_position = xf * STEHT + Vector3(0, 0.05, 0)
	lp.velocity = Vector3.ZERO
	lp.yaw = xf.basis.get_euler().y
	lp.pitch = 0.0
	main.cfg["mitspiel_hinweis"] = 3  # wer schon mitspielt, dem muss Lumi den Platz nicht mehr zeigen (dorf.gd)
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 60.0
		cam.set_cull_mask_value(fk.SPRECH_EBENE, false)
		add_child(cam)
		ebene = CanvasLayer.new()
		ebene.layer = 3
		add_child(ebene)
		anzeige = ANZEIGE.new()
		anzeige.b = self
		main.im_rand(ebene).add_child(anzeige)
		var vorn := CanvasLayer.new()
		vorn.layer = 4
		add_child(vorn)
		blende = ColorRect.new()
		blende.set_anchors_preset(Control.PRESET_FULL_RECT)
		blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vorn.add_child(blende)
	cam.attributes = lp.cam.attributes
	cam.global_position = xf * KAMERA
	cam.look_at(xf * BLICK)
	cam.make_current()
	if not "--ohne-bandruhe" in OS.get_cmdline_user_args():
		ruhe.start(cam)
	ebene.visible = true
	anzeige.neu()
	anzeige.art = preload("res://bandart.gd").satz(wer[main._my_id()][0])
	anzeige.art_t = anzeige.ART_S
	main.ui_root.visible = false
	main.play_sfx("ping")
	_abdunkeln()


func _abdunkeln() -> void:
	blende.color = ruhe.saal.NACHT
	blende.create_tween().tween_property(blende, "color:a", 0.0, 0.7).set_delay(0.12)


func _aufhoeren() -> void:
	spiele = false
	ruhe.ende()
	ueb = null
	aus_t = 0.35  # die Taste zum Aufhören soll nicht gleich das Nächste benutzen
	main.ui_root.visible = true
	if ebene:
		ebene.visible = false
		_abdunkeln()
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	lp.cam.make_current()
	if war_ego and not lp.first_person:
		lp.toggle_view()
	if war_oben:
		lp.sicht_oben(true)


## freund: auf den warten wir, bis dahin übe ich mit
@rpc("authority", "call_local", "reliable")
func ueben_los(freund := "") -> void:
	ueb_freund = freund
	if headless:
		return
	var n := []
	for k in 4:
		n.append([2400 + k * 1500, [1, 2, 0, 3][k], 0, false, -1, [55, 60, 64, 67][k], 700, true])
	ueb = BN.Lauf.new(n)
	ueb_t = 0.0


func _ueben_aus() -> void:
	ueb = null
	main.cfg["band_geuebt"] = true
	main._save_settings()


## Üben: die Scheibe wartet auf dem Knopf, bis die richtige Taste kommt
func _ueben(delta: float) -> void:
	var offen := -1
	for i in ueb.noten.size():
		if ueb.st[i] == 0:
			offen = i
			break
	if offen < 0:
		ueb_t += delta * 1000.0
		if ueb_t > ueb.noten[-1][0] + 1100.0:
			_ueben_aus()
			req_geuebt.rpc_id(1)
		return
	ueb_t = minf(ueb_t + delta * 800.0, ueb.noten[offen][0])
	ueb.fern(ueb_t)


## Saite, deren Taste beim Üben gerade gebraucht wird, sonst -1
func ueb_saite() -> int:
	if ueb:
		for i in ueb.noten.size():
			if ueb.st[i] == 0:
				return ueb.noten[i][1] if ueb.noten[i][0] - ueb_t < 500.0 else -1
	return -1


func _input(e: InputEvent) -> void:
	if not spiele or headless or main.overlay_kind != "":
		return
	var fo := get_viewport().gui_get_focus_owner()
	if fo is LineEdit or fo is TextEdit:
		return
	if fk.bandzettel.eingabe(e) or fk.bandsprung.eingabe(e) or fk.bandwahl.eingabe(e) or fk.bandhaare.eingabe(e):
		pass
	elif e is InputEventKey:
		var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if c >= KEY_F1 and c <= KEY_F12:
			return
		if e.echo:
			pass
		elif TASTE.has(c):
			druck(TASTE[c], e.pressed)
		elif e.pressed and c == KEY_SPACE:
			harz()
		elif e.pressed and c in [KEY_E, KEY_ESCAPE]:
			req_weg.rpc_id(1)
	elif e is InputEventJoypadButton:
		if PAD.has(e.button_index):
			druck(PAD[e.button_index], e.pressed)
		elif e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			harz()
		elif e.pressed and e.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
			req_weg.rpc_id(1)
	elif not (e is InputEventMouse and not main.mobile):
		return
	get_viewport().set_input_as_handled()


func druck(s: int, an: bool) -> void:
	var b = bahnen.get(main._my_id())
	if b == null:
		return
	b.n.taste(s, an)
	if fk.bandmehr.frage.an:
		if an:
			fk.bandmehr.frage.druck(s)
		return
	var l: RefCounted = ueb if ueb else b.l
	if l == null:
		return
	if not an:
		if l.haelt.has(s):
			l.los(s)
			tat.rpc(LOS, -1, int(l.punkte), l.serie)
		return
	if ueb == null and (fk.bandshow.wirbel_druck(s, l) or frei.druck(s, l)):
		return
	var stumm: bool = not l.voll
	var r: Array = l.druck(s, meine_zeit())
	match r[0]:
		"leer":
			if ueb:
				main.play_sfx("klack", null, -14.0, 0.8)
				anzeige.wort("Warte, bis die Scheibe auf dem Knopf liegt!", 1)
			elif not l.im_lied(meine_zeit()) or frei.welche(meine_zeit(), 0.0, frei.RAND) >= 0:
				main.play_sfx("klack", null, -14.0, 0.8)
			elif schief(main._my_id()):
				tat.rpc(SCHIEF, -1, int(l.punkte), 0)
				anzeige.wort("Schief!", 2)
		"halb":
			pass
		_:
			var e: Array = l.noten[r[1]]
			_getroffen(main._my_id(), e, r[0] == "perfekt", stumm)
			main.play_sfx("holzblock", null, -20.0, 1.5)
			anzeige.wort("Perfekt!" if r[0] == "perfekt" else "Gut!", 0 if r[0] == "perfekt" else 1)
			if not ueb:
				tat.rpc(PERFEKT if r[0] == "perfekt" else GUT, r[1], int(l.punkte), l.serie)
				anzeige.reihe(l)


func harz() -> void:
	var b = bahnen.get(main._my_id())
	if b and b.l and not ueb and b.l.zuenden(meine_zeit()):
		tat.rpc(HARZ, -1, int(b.l.punkte), b.l.serie)
		fest(main._my_id())
		anzeige.wort("Das Harz brennt! Doppelte Punkte!", 0)


func _verpasst(l: RefCounted, weg_: Array, voll: bool) -> void:
	tat.rpc(DANEBEN, weg_[-1], int(l.punkte), 0)
	if voll:  # nur beim ersten Mal, sonst quietscht es ohne Ende
		schief(main._my_id())
		anzeige.wort("Daneben", 2)


## Das Lied ist vorbei: Sterne zeigen, Stufe anpassen, dem Host melden
func _abrechnen(b: Dictionary) -> void:
	b.fertig = true
	var l: RefCounted = b.l
	if l.noten.size() < 8 or l.i0 < l.noten.size() * 0.9:
		return
	var ganz: bool = l.noten[0][0] < 12000
	var rek: Array = bestenliste(str(b.titel))
	var vorher := 0
	for e in rek:
		if e[0] == fk.ich():
			vorher = int(e[2])
	anzeige.ergebnis(l, str(b.titel), ganz and l.treffer * 2 >= l.noten.size() and l.punkte > vorher)
	fk.bandhaare.melden()
	req_ergebnis.rpc_id(1, l.treffer, l.noten.size(), l.beste, int(l.punkte), ganz)
	var st: int = int(main.cfg.get("band_stufe", 0))
	var neu := clampi(st + (1 if l.quote() >= 0.9 else (-1 if l.quote() < 0.6 else 0)), 0, BN.STUFEN - 1)
	if neu != st:  # die Bahn wird von selbst voller oder leerer, ohne dass man etwas einstellt
		anzeige.karte["stufe"] = "Du bist gut! Jetzt kommen mehr Scheiben und mehr Trinkgeld." if neu > st else "Jetzt kommen etwas weniger Scheiben."
		main.cfg["band_stufe"] = neu
		main._save_settings()
		req_stufe.rpc_id(1, neu)


# ---------------------------------------------------------------- jedes Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or main.prog.is_empty() or main.dorf == null:
		return
	if multiplayer.is_server():
		_host(delta)
	elif frag_t > 0.0:
		frag_t -= minf(delta, 0.1)
		if frag_t <= 0.0:
			req_takt.rpc_id(1)
	if headless or main.local_player == null:
		return
	if aus_t > 0.0 and not spiele:
		aus_t -= delta
		if aus_t <= 0.0:
			main.dorf.modus = ""
	for s in wer:
		_bahn_tick(s, delta)
	if not wer.is_empty() and main.juke.playing:
		_vorzaehlen()
	ruhe.tick(delta)
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_tafel_tick()


func _bahn_tick(s: int, delta: float) -> void:
	var ich: bool = s == main._my_id()
	if not bahnen.has(s):
		var n: Node3D = BAHN.new()
		n.main = main
		n.fk = fk
		main.add_child(n)
		n.global_transform = ort(wer[s][1])
		n.bauen(ich)
		n.scale = Vector3.ONE * 0.02
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bahnen[s] = {"n": n, "l": null, "key": 0, "fertig": true, "spur": wer[s][1], "titel": ""}
	var b: Dictionary = bahnen[s]
	var juke = main.juke
	var t := meine_zeit() if ich else zeit()
	if ich and ueb:
		_ueben(delta)
		if ueb:
			b.n.bild(ueb_t, ueb, PackedInt32Array(), delta)
		return
	if ich and b.l and not b.fertig and (not juke.playing or b.key != juke.start_ms or not b.l.noten.is_empty() and t > b.l.noten[-1][0] + b.l.noten[-1][2] + 1300.0 and not fk.bandshow.wartet(t)):
		_abrechnen(b)
	if juke.playing and not juke.auto and not juke.lied.is_empty() and b.key != juke.start_ms:
		b.key = juke.start_ms
		b.titel = juke.title
		b.fertig = false
		b.n.leeren()
		b.l = BN.Lauf.new(BN.bahn(juke.lied, wer[s][0], wer[s][2], wer[s][3]))
	if b.l:
		if ich:
			var voll: bool = b.l.voll
			var w: Array = b.l.lauf(t)
			if not w.is_empty():
				_verpasst(b.l, w, voll)
			pkt[s] = [int(b.l.punkte), b.l.serie]
		else:
			b.l.fern(t)
	b.n.offen = frei.welche(t, 300.0) >= 0
	if ich:
		frei.tick()
	b.n.bild(t, b.l, juke.lied.get("schlag", PackedInt32Array()), delta)
	b.n.schild.text = "" if ich else "%s  %s" % [main._pname(s), punkte_text(int(pkt.get(s, [0, 0])[0]))]


## Vier Schläge zum Einzählen, bevor das Lied losgeht
func _vorzaehlen() -> void:
	var t: float = main.juke.jetzt()
	if t >= 0.0 or zaehl_i >= 4 or main.juke.auto:
		return
	var schlag: float = minf(main.juke.beat_ms, 520.0)
	if t >= -(4 - zaehl_i) * schlag:
		zaehl_i += 1
		main.play_sfx("holzblock", main.drum_p, -4.0, 1.25 if zaehl_i == 1 else 1.0, true)


static func punkte_text(n: int) -> String:
	var t := str(n)
	return t.left(-3) + "." + t.right(3) if n >= 1000 else t


# ---------------------------------------------------------------- Instrument am Körper (gitarre.arme fragt zuerst hier)

func arme(p: Node) -> bool:
	var alt := p.model.get_node_or_null("BandInstrument") as Node3D
	var str_: Dictionary = fk.strassenmusik.spieler.get(p.peer_id, fk.vogelband.spieler.get(p.peer_id, {}))   # Runde 215: dieselben Instrumente im Wald
	if not wer.has(p.peer_id) and str_.is_empty():
		if alt:
			alt.queue_free()
			alt.name = "weg"
			p.shown_sammel = -9
			p.arm_l.rotation = Vector3(0, 0, -0.15)
			p.arm_r.rotation = Vector3(0, 0, 0.15)
			var eig = p.model.get_node_or_null("EigeneGitarre")
			if eig:
				eig.visible = true
		return false
	var w: int = wer[p.peer_id][0] if str_.is_empty() else str_.w
	var art: int = w + 1000 * fk.bandbuch.stuecke(p.player_name).size() + (500 if w == 17 and fk.bandmehr.gold_stock(p.player_name) else 0)  # neuer Schmuck: Instrument neu bauen
	if alt == null or int(alt.get_meta("w")) != art:
		if alt:
			alt.queue_free()
			alt.name = "weg"
		alt = _instrument(w)
		if INSTR_216.has(w):
			fk.bandmehr.instrument(alt, w, p.player_name)
		alt.name = "BandInstrument"
		alt.set_meta("w", art)
		fk.bandbuch.schmuck(alt, w, p.player_name)
		p.model.add_child(alt)
		var eig = p.model.get_node_or_null("EigeneGitarre")
		if eig:
			eig.visible = false
	for t in p.tools:
		t.visible = false
	p.sammel.visible = false
	var stoss := [0.0, 0.0, 0.0, 0.0]
	if bahnen.has(p.peer_id):
		stoss = bahnen[p.peer_id].n.blitz
	elif not str_.is_empty():
		stoss = str_.stoss
	var li: float = maxf(stoss[0], stoss[1])
	var re: float = maxf(stoss[2], stoss[3])
	var l := Vector3(-0.3, 1.0, -0.4)
	var r := Vector3(0.3, 1.0, -0.4)
	match w:
		SATZ.FRITZ:
			var hals := Vector3(-0.92, 0.38, 0)
			l = Vector3(0.1, 0.86, -0.48) + hals * (0.58 - 0.12 * re + 0.1 * li)
			r = Vector3(0.16, 0.92 - 0.14 * maxf(li, re), -0.56)
		SATZ.RONNY:
			l = Vector3(-0.2, 1.55 - 0.12 * li, -0.5)
			r = Vector3(0.1, 1.0 - 0.1 * maxf(li, re), -0.55)
		SATZ.TIKI:
			l = Vector3(-0.03, 1.24 + 0.03 * li, -0.5)
			r = Vector3(0.03, 1.1 + 0.03 * re, -0.6)
		11:
			l = Vector3(-0.03, 1.24 + 0.03 * li, -0.5)
			r = Vector3(0.03, 1.1 + 0.03 * re, -0.6)
		12:  # singt: ein Arm hält das Mikrofon, der andere schwingt mit
			l = Vector3(-0.7, 1.0 + 0.5 * maxf(li, re), -0.35)
			r = Vector3(0.12, 1.2, -0.5)
		16, 17:
			var h: Array = fk.bandmehr.haende(alt, w, stoss)
			l = h[0]
			r = h[1]
		_:  # Trommeln und Marimba: beide Hände schlagen
			l = Vector3(-0.2 - 0.1 * stoss[0], 1.12 - 0.26 * li, -0.55)
			r = Vector3(0.2 + 0.1 * stoss[3], 1.12 - 0.26 * re, -0.55)
	if w >= BN.HOLZ:
		var h: Array = fk.klangholz.haende(fk.klangholz.AB + w - BN.HOLZ, stoss.find(stoss.max()) * 2, maxf(li, re))
		l = h[0]
		r = h[1]
	alt.position = p.vorn
	p.arm_zu(p.arm_l, l)
	p.arm_zu(p.arm_r, r)
	return true


func _instrument(w: int) -> Node3D:
	var n := Node3D.new()
	if w >= BN.HOLZ:
		var brust := Node3D.new()
		brust.position = Vector3(0, 1.0, -0.42)
		n.add_child(brust)
		fk.klangholz.modell(brust, fk.klangholz.AB + w - BN.HOLZ)
		fk.klangholz.vorbereiten(fk.klangholz.AB + w - BN.HOLZ)
		return n
	if INSTR_216.has(w):
		return n
	match w:
		10:
			fk.teil(n, "band7", "Pauke", Vector3(0, 0.28, -0.78), 0.0, 1.05)
		11:
			fk.teil(n, "spass", "IFloete", Vector3(0, 1.34, -0.37), 0.0, 0.75).rotation.x = -0.55
		12:
			fk.teil(n, "band2", "Mikro", Vector3(0.1, 1.02, -0.42), 0.0, 0.32)
		SATZ.FRITZ:
			fk.teil(n, "gitarre", "Gitarre", Vector3(0.1, 0.86, -0.45)).basis = Basis(Vector3.BACK, 1.19)
		SATZ.RONNY:
			fk.teil(n, "dorf", "Kontrabass", Vector3(0.05, 0, -0.62), 0.0, 0.92).rotation = Vector3(0.1, 0, 0.12)
		SATZ.TIKI:
			fk.teil(n, "spass", "IFloete", Vector3(0, 1.34, -0.37)).rotation.x = -0.55
		SATZ.FINE:
			fk.teil(n, "dorf", "Marimba", Vector3(0, 0, -0.75))
		_:
			for x in [-0.24, 0.24]:
				fk.teil(n, "spass", "Trommel", Vector3(x, 0.1, -0.62), 0.0, 0.8)
	return n


# ---------------------------------------------------------------- Fenster, Tafel

func oeffnen() -> void:
	fenster = "platz"
	wahl = -1
	fk.oeffnen(self, main.dorf.spot_pos())


func bestenliste(titel: String) -> Array:
	return main.prog.get("bandheld", {}).get(titel, [])


func fill() -> void:
	if fenster == "tafel":
		_fill_tafel()
	elif fenster == "lieder" and wer.is_empty() and not fremd():
		_fill_lieder()
	else:
		_fill_platz()


func _fill_platz() -> void:
	var g = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "SPIEL MIT DER BAND"
	var l := lieder()
	var laeuft: bool = main.juke.playing and not main.juke.auto
	fk.bandsuche.ziel_kachel(o)
	if wer.is_empty() and not fremd():
		if wahl < 0 and not laeuft:
			wahl = fk.wunschabend.als_naechstes()
			if wahl < 0:
				wahl = fk.bandwahl.zufall()
		var t: String = main.juke.title if wahl < 0 else l[wahl]
		g.kachel(o, lied_bild(t), g.GOLD, t, "Läuft gerade." if wahl < 0 else _lied_text(t), [["Lied aussuchen", true, func():
			fenster = "lieder"
			main._fill_overlay()]], "card_max", -1, true)
	elif laeuft:
		g.hinweis(o, "Gerade spielt die Band \"%s\". Du steigst einfach mit ein." % main.juke.title)
	g.hinweis(o, "Such dir ein Instrument aus. Bunte Scheiben rutschen auf dich zu. Tipp auf das Feld, sobald eine auf dem Knopf liegt." if main.mobile else "Such dir ein Instrument aus. Bunte Scheiben rutschen auf dich zu. Liegt eine auf dem Knopf, drückst du D, F, J oder K.")
	fk.bandkampf.kachel(o)
	var ra: GridContainer = g.raster(o)
	if fk.buehne.offen():
		g.hinweis(o, fk.buehne.satz())
	var mit := instrumente()
	for w in mit:
		var da := ""
		for s in wer:
			if wer[s][0] == w:
				da = main._pname(s)
		var i: Array = mit[w]
		g.kachel(ra, i[1], g.GOLD, i[0], "Hier spielt schon %s." % g.roh(da) if da != "" else preload("res://bandart.gd").satz(w), [["Nehmen", da == "", func():
			main.open_overlay("")
			req_platz.rpc_id(1, w, int(main.cfg.get("band_stufe", 0)), wahl, not bool(main.cfg.get("band_geuebt", false)))]])
	fk.bandmehr.kachel(o)   # Runde 216: unter den Instrumenten, die kommen zuerst
	fk.bandkleid.kachel(o)
	fk.bandnieten.kachel(o)   # Runde 219
	fk.bandname.kachel(o)


## Was unter einem Lied steht: die eigenen Sterne, sonst wer vorn auf der Tafel ist
func _lied_text(t: String) -> String:
	var top := bestenliste(t)
	var wunsch: String = fk.wunschabend.wer_will(t)
	if wunsch != "":
		return tr("%s wünscht sich heute dieses Lied.") % tr(wunsch)
	if top.is_empty():
		return "Hier steht noch niemand auf der Tafel."
	for e in top:
		if str(e[0]) == fk.ich():
			return ("Goldene Schallplatte! Dein bestes Spiel: %d von 5 Sternen" if t in fk.goldplatten.von(fk.ich()) else "Dein bestes Spiel: %d von 5 Sternen") % int(e[1])
	return "Vorn auf der Tafel: %s mit %d Sternen." % [main.guistil.roh(str(top[0][0])), int(top[0][1])]


## Alle Lieder auf einmal, ein Tipp auf eine Kachel genügt
func _fill_lieder() -> void:
	lieder_liste("Tipp auf das Lied, das ihr spielen wollt." if main.mobile else "Klick auf das Lied, das ihr spielen wollt.", wahl, func(i):
		wahl = i
		fenster = "platz"
		main._fill_overlay())


func lieder_liste(hinweis: String, jetzt_: int, nimm: Callable) -> void:
	var g = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "WELCHES LIED?"
	g.hinweis(o, hinweis)
	if fk.waldlieder.vorschau() != "":
		g.hinweis(o, fk.waldlieder.vorschau())
	var ra: GridContainer = g.raster(o)
	var l := lieder()
	for i in l.size():
		var k: PanelContainer = g.kachel(ra, lied_bild(l[i]), g.GOLD, l[i], _lied_text(l[i]), [], "card_max" if i == jetzt_ else "card")
		var b := Button.new()
		b.name = "Lied%d" % i
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.tooltip_text = ""
		for s in ["normal", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var hell := StyleBoxFlat.new()
		hell.bg_color = Color(1.0, 0.8, 0.3, 0.25)
		hell.set_corner_radius_all(10)
		hell.set_expand_margin_all(8)
		b.add_theme_stylebox_override("hover", hell)
		b.pressed.connect(nimm.bind(i))
		k.add_child(b)


func _fill_tafel() -> void:
	var g = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "DIE BESTEN DER BAND"
	var alle: Dictionary = main.prog.get("bandheld", {})
	if alle.is_empty():
		fk.bandsuche.ziel_kachel(o)
		g.hinweis(o, "Hier ist noch alles leer. Stell dich vor die Bühne und spiel ein Lied bis zum Ende mit.")
		return
	fk.bandsuche.ziel_kachel(o)
	if fk.buehne.offen():
		g.hinweis(o, fk.buehne.satz())
	var ra: GridContainer = g.raster(o)
	for t in alle:
		var z := []
		for k in mini(BESTE, alle[t].size()):
			var e: Array = alle[t][k]
			z.append("%d. %s   %s   %s" % [k + 1, g.roh(str(e[0])), "★".repeat(int(e[1])), punkte_text(int(e[2]))])
		g.kachel(ra, lied_bild(str(t)), g.GOLD, str(t), "\n".join(z), [])


func _tafel_tick() -> void:
	if tafel == null or not is_instance_valid(tafel):
		tafel = Node3D.new()
		tafel.name = "BandTafel"
		main.add_child(tafel)
		tafel.global_position = main.FIRE_POS + TAFEL
		tafel.rotation.y = atan2(TAFEL.x, TAFEL.z)  # schaut zum Feuer
		fk.teil(tafel, "bandheld", "Tafel", Vector3(0, 1.45, 0))
		for x in [-0.55, 0.55]:
			fk.rolle(tafel, 0.06, 0.75, Vector3(x, 0.36, 0.0), Color(0.33, 0.2, 0.12))
		fk.kollision(tafel, [[Vector3(1.4, 2.5, 0.3), Vector3(0, 1.25, 0)]])
		tafel_text = fk.schild(tafel, "", Vector3(0, 1.45, -0.075), 21, Color(0.28, 0.15, 0.06))
		tafel_text.width = 250.0
		tafel_text.visibility_range_end = 30.0
	var titel: String = main.juke.title if main.juke.playing and not bestenliste(main.juke.title).is_empty() else (str(main.prog.bandheld.keys()[-1]) if not main.prog.get("bandheld", {}).is_empty() else "")
	var t := "Die Besten\n\nHier ist noch Platz\nfür deinen Namen."
	if titel != "":
		t = titel + "\n"
		for e in bestenliste(titel).slice(0, BESTE):
			t += "\n%s  %s" % [str(e[0]).left(12), "★".repeat(int(e[1]))]
	if tafel_text.text != t:
		tafel_text.text = t


func target(_p: Vector3) -> Array:
	return ["tafel"] if tafel and is_instance_valid(tafel) and tafel.is_inside_tree() and wer.is_empty() and fk.schaut(tafel.global_position + Vector3(0, 1.4, 0), 6.0, 0.93) else []


func prompt(_t: Array) -> String:
	return "[E] Nachsehen, wer mit der Band am besten gespielt hat"


func use(_t: Array) -> void:
	fenster = "tafel"
	fk.oeffnen(self, tafel.global_position)


func offen() -> bool:
	return true


func innen_check() -> Array:
	return []


func harz_da() -> bool:
	var b = bahnen.get(main._my_id())
	return b != null and b.l != null and ueb == null and b.l.harz_voll(meine_zeit())
