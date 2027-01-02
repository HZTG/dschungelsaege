extends "res://spassort.gd"
## Update 170 "Großes Konzert": Am Konzert-Bogen hängt ein Plakat. Einmal in jedem Kapitel lädt man damit alle ein:
## - Einlass: die Leute kommen über die Weststraße und stellen sich vor die Bühne.
## - Vorband: drei Affen mit Banjo und Trommeln, mutig und schief, oder jemand aus den Zonen (konzertschau.gd). Fritz' Band hört zu.
## - Hauptkonzert: zwei Lieder, die man sich vorher aussucht (Update 198), sonst zwei aus dem Karaoke. Wer mitspielt (Mitspiel-Platz oder Instrument), macht die Stimmung besser, zuhören reicht auch.
## - Zugabe mit Raketen. Fünf Sterne unter dem Bogen zeigen die Stimmung, bei guter Stimmung tanzt der Wald (waldtanz.gd).
## Das Publikum (leute_*) nutzt auch bandtour.gd. Daten: main.prog.konzert {s: {Kapitel: [Sterne, Namen]}, hin: Kapitel mit Hinweis,
## r: Runde, zu der s gehört, alt: {Runde: Sterne zusammen}}

const PLATZ := AABB(Vector3(-0.6, -0.8, -0.2), Vector3(1.2, 1.6, 0.4))
const RINGE := [14.0]
const PLAKAT := Vector3(3.7, 1.75, -0.5)       # am Bogen, an der Säule neben der Oststraße
const EINLASS_S := 22.0
const VOR_S := 25.0             # so lange spielen die Affen, die Musiker aus dem Wald so lange wie ihr Lied (konzertschau.gd)
const AUS_S := 12.0
const RUF := 90.0               # wer näher ist, hört Fritz rufen (_sag), alle anderen werden gefragt
const WEIT := 34.0
const LIEDER := [[0, 2], [1, 0], [2, 1], [0, 1], [2, 0]]   # je Kapitel zwei Lieder aus karaoke.gd, wenn niemand andere aussucht
const ZUGABE := 3
const ACHTEL_MS := 230
const LIED_AUS := 100000000   # ms weit hinter jedem Lied-Ende: war es beim Speichern gerade vorbei, bleibt es vorbei
## Die Vorband: Zahl = Taste auf dem Banjo (campmusik.NOTEN), x = daneben, - = Pause
const VOR := "0 2 4 2 5 4 2 - 0 2 4 2 x - - - 1 3 5 3 6 5 3 - 7 5 4 2 0 - x - 0 2 4 2 5 4 2 - 4 5 4 2 1 1 x x 0 - - - x - - - 7 6 5 4 3 2 1 0 - - - - - - x -"
const TEXT := {"einlass": "Die Leute kommen!", "vorband": "Die Vorband: %s", "haupt": "Fritz' Dschungelband", "zugabe": "Zugabe!", "aus": "Das war schön!"}

var phase := ""
var seit := 0.0               # Sekunden in dieser Phase
var stim := 0.0               # Stimmung 0 bis 1 (Host rechnet, alle bekommen sie)
var kap := 0
var sterne: Array = []        # je Stern {an, aus}
var titel_soll := ""
var pause := 0.0              # Host: Applaus zwischen zwei Liedern
var lied_n := 0
var acc := 0.0
var hin_t := 0.0
var vor_i := 0
var leute: Array = []
var leute_hin := Vector3.ZERO     # dorthin schauen sie
var leute_von := Vector3.ZERO     # von dort kommen sie
var programm := [10, 11]       # Host: die zwei Lieder, Nummern wie in bandheld.lieder()
var wunsch := [-1, -1]         # was in meinem Fenster ausgesucht ist, -1 = wie auf dem Plakat
var liste := -1                # welches der beiden Lieder ich gerade aussuche
var schluss := 0               # so viele Sterne gab es


func offen() -> bool:
	return band_offen(0)


func daten() -> Dictionary:
	return main.prog.get("konzert", {})


## Host: jede neue Runde hängt wieder fünf neue Plakate auf. Die Sterne von früher bleiben als Summe stehen
func _neue_runde() -> void:
	var d: Dictionary = main.prog.get("konzert", {})
	if d.is_empty() or int(d.get("r", 1)) == int(main.season):
		return
	var summe := 0
	for k in d.get("s", {}):
		summe += int(d.s[k][0])
	var alt: Dictionary = d.get("alt", {})
	if summe > 0:
		alt[str(int(d.get("r", 1)))] = summe
	main.prog["konzert"] = {"s": {}, "hin": -1, "r": int(main.season), "alt": alt}
	main.sync_prog.rpc(main.prog)


func schon(k: int) -> bool:
	return daten().get("s", {}).has(str(k))


## Update 206: Ist das Konzert vom Kapitel gespielt, gibt es alle paar Camp-Nächte einen Zugabe-Abend: eins der gespielten Feste noch einmal, reihum
func zugabe_abend() -> bool:
	return schon(fk.kapitel.jetzt())


## Welches der fünf Feste ist als Nächstes dran?
func thema() -> int:
	var k: int = fk.kapitel.jetzt()
	if not schon(k):
		return k
	var da: Array = daten().s.keys().map(func(x): return int(x))
	da.sort()
	return da[int(daten().get("zn", 0)) % da.size()]


static func zahl(s: float) -> int:
	return clampi(ceili(s * 5.0), 1, 5)


## So stark darf der Wald tanzen
func wald() -> float:
	if phase == "zugabe":
		return maxf(0.7, stim)
	return clampf(stim * 1.3 - 0.35, 0.0, 1.0) if phase == "haupt" and pause <= 0.0 else 0.0


## Die Band wartet: beim Einlass und solange die Affen spielen
func band_wartet() -> bool:
	return phase in ["einlass", "vorband"]


## Konzert oder Tour: Fritz spielt nichts von sich aus, und Liederwünsche warten
func still() -> bool:
	return phase != "" or fk.bandtour.unterwegs()


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start(a := -1, b := -1) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "" or not offen() or not spieler_nah(s, 9.0):
		return
	var nein := hindernis()
	if nein != "":
		main._tell(s, nein)
		return
	beginnen([a, b])
	for p in main.players_node.get_children():   # wer im Wald ist, soll es nicht verpassen: so ein Konzert gibt es selten
		if p.peer_id != s and p.global_position.distance_to(feuer()) >= RUF:
			main.frage.stellen.rpc_id(p.peer_id, "konzert", main._pname(s), "")


## Host: Einlass. Auch das Insel-Konzert fängt so an (inselkonzert.gd), mit drei Liedern
func beginnen(lieder: Array) -> void:
	kap = thema()
	stim = 0.1
	lied_n = 0
	programm = _programm(kap, lieder)
	main.stop_song.rpc()
	stand.rpc("einlass", 0.0, kap, stim, 0)


## Runde 203, für den Spielstand (prog.konzert_lauf): wo das Konzert gerade ist
func sichern() -> Dictionary:
	if phase == "":
		return main.prog.get("konzert_lauf", {})   # gerade geladen, es geht gleich weiter
	var laeuft_: bool = main.juke.playing and main.juke.title == titel_soll
	return {"ph": phase, "seit": seit, "stim": stim, "kap": kap, "n": lied_n, "lieder": programm, "pause": maxf(0.0, pause),
		"ms": maxi(0, main.juke.jetzt()) if laeuft_ else LIED_AUS, "schluss": schluss, "insel": int(fk.inselkonzert.an)}


## Host: nach dem Laden geht das Konzert an derselben Stelle weiter
func _weiterspielen() -> void:
	var d: Dictionary = main.prog.konzert_lauf
	main.prog.erase("konzert_lauf")
	var ph := str(d.get("ph", ""))
	if not ph in TEXT:
		return
	lied_n = int(d.get("n", 0))
	programm = _programm(clampi(int(d.kap), 0, LIEDER.size() - 1), d.lieder.map(func(i): return int(i)))
	main.stop_song.rpc()
	if int(d.get("insel", 0)) > 0:
		fk.inselkonzert.gross.rpc(true)
	stand.rpc(ph, float(d.seit), int(d.kap), float(d.stim), int(d.schluss))
	pause = float(d.pause)
	if ph == "haupt" and pause <= 0.0:
		_spiele(programm[mini(lied_n, programm.size() - 1)], int(d.ms))
	elif ph == "zugabe":
		fk.campfest.los.rpc("Zugabe! Alle tanzen mit.", true)
		_spiele(main.juke.SONGS.size() + ZUGABE, int(d.ms))


## Warum geht es gerade nicht? "" = es geht. ruhe = false: das Insel-Konzert wartet nicht auf den nächsten Zugabe-Abend
func hindernis(ruhe := true) -> String:
	if ruhe and zugabe_abend() and fk.naechte(str(daten().get("zug", ""))) > 0:
		return tr("Die Band ruht sich vom letzten Konzert aus.") + " " + tr(fk.naechte_text(str(daten().zug)))
	if main.band_pause():
		return "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder."
	if fk.karaoke.phase != "":
		return "Am Mikrofon singt gerade jemand. Danach kann es losgehen."
	if fk.campfest.laeuft():
		return "Erst feiern wir das Fest zu Ende. Danach kann es losgehen."
	if fk.get("bandtour") and fk.bandtour.unterwegs():
		return "Die Band ist gerade auf Tour. Sie kommt bald zurück."
	return fk.bandheld.mitten_drin()


## Die zwei Lieder als Nummern in bandheld.lieder(). Was nicht ausgesucht ist, steht so auf dem Plakat
func _programm(k: int, wahl_: Array) -> Array:
	var l: Array = fk.bandheld.lieder()
	return range(clampi(wahl_.size(), 2, 3)).map(func(i): return wahl_[i] if i < wahl_.size() and wahl_[i] >= 0 and wahl_[i] < l.size() else main.juke.SONGS.size() + LIEDER[k][i % 2])


## i: Nummer in bandheld.lieder()
func _spiele(i: int, ab := 0) -> void:
	titel_soll = str(fk.bandheld.lieder()[i])
	pause = 0.0
	acc = -2.0
	main.play_song_z.rpc(titel_soll, main.juke.SATZ.packen(fk.bandheld.BN.laenger(fk.bandheld._noten(i))), "Fritz", ab)


func _host(delta: float) -> void:
	if phase == "" and main.prog.has("konzert_lauf"):
		if not (main.menues and is_instance_valid(main.menues.lade_ebene)):   # hinter dem Ladebild hört es keiner
			_weiterspielen()
		return
	if phase == "":
		_neue_runde()
		_plakat_hinweis(delta)
		return
	if main.band_pause():
		stand.rpc("", 0.0, kap, 0.0, 0)
		main._send_team(0, "Die Band macht Pause. Das Konzert holt ihr später nach.")
		return
	match phase:
		"einlass":
			if seit > EINLASS_S:
				stand.rpc("vorband", 0.0, kap, stim, 0)
		"vorband":
			if seit > fk.konzertschau.vor_s():
				stand.rpc("haupt", 0.0, kap, stim, 0)
				_spiele(programm[0])
		"haupt":
			_haupt(delta)
		"zugabe":
			acc += delta
			if acc > 1.0 and (not main.juke.playing or main.juke.title != titel_soll):
				stand.rpc("aus", 0.0, kap, stim, schluss)
		"aus":
			if seit > AUS_S:
				stand.rpc("", 0.0, kap, 0.0, schluss)
				fk.autogramm.beginnt()
				main._start_next_song()


func _haupt(delta: float) -> void:
	if pause > 0.0:
		pause -= delta
		if pause > 0.0:
			return
		if lied_n < programm.size():
			_spiele(programm[lied_n])
		else:
			_fertig()
		return
	acc += delta
	if acc < 1.0:
		return
	acc = 0.0
	if not main.juke.playing or main.juke.title != titel_soll:
		lied_n += 1
		pause = 3.5
		klatschen.rpc()
		return
	stim = clampf(stim + zuwachs(_mitspiel()), 0.0, 1.0)
	fk.campmusik.kombo[-7] = [int(stim * 24.0), Time.get_ticks_msec()]
	laune.rpc(stim)


## Je Sekunde: wer nur zuhört, kommt in zwei Liedern auf drei bis vier Sterne, wer gut mitspielt, auf fünf
static func zuwachs(q: float) -> float:
	return 0.0052 + 0.008 * q


## Wie gut spielen die Leute gerade mit? 0 bis 1
func _mitspiel() -> float:
	var ms := Time.get_ticks_msec()
	var q := 0.0
	for p in fk.campmusik.kombo:
		if p > 0:
			q = maxf(q, float(fk.campmusik.kombo[p][0]) / 12.0)
	for p in fk.campmusik.haelt:
		if ms - int(fk.campmusik.ton_ms.get(p, -99999)) < 3000:
			q += 0.5
	return clampf(q, 0.0, 1.0)


func _fertig() -> void:
	schluss = zahl(stim)
	var nah_: Array = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(bogen()) < WEIT)
	var namen := " und ".join(nah_.map(func(p): return main._pname(p.peer_id)))
	var d: Dictionary = main.prog.get_or_add("konzert", {"r": int(main.season)})
	var frueher: Array = d.get_or_add("s", {}).get(str(kap), [])
	if frueher.is_empty() or int(frueher[0]) < schluss:   # beim Zugabe-Abend zählt das bessere Mal
		d.s[str(kap)] = [schluss, namen]
	if not frueher.is_empty():
		d["zn"] = int(d.get("zn", 0)) + 1
	d["zug"] = "c%d" % main.draussen.klima.tage()
	d["zh"] = 0
	for p in nah_:
		var g: float = fk.preis((8.0 + 2.0 * schluss) * (1.0 if frueher.is_empty() else 0.5))
		main.money += g
		fk.buff(p.peer_id, "ohrwurm", 600.0)
		fk.erfahrung.geben(p.peer_id, "lied")
		main._tell(p.peer_id, "Die Leute jubeln und werfen Münzen: %s." % main.fmt(g))
	stand.rpc("zugabe", 0.0, kap, stim, schluss)
	fk.campfest.los.rpc("Zugabe! Alle tanzen mit.", true)
	main._send_team(0, "Das große Konzert bekommt %d von 5 Sternen." % schluss)
	main.sync_prog.rpc(main.prog)
	_spiele(main.juke.SONGS.size() + ZUGABE)


## Neues Kapitel, neues Plakat: einmal Bescheid sagen (zum ersten Mal sagt es spassort.BAND)
func _plakat_hinweis(delta: float) -> void:
	hin_t += delta
	if hin_t < 150.0 or not offen():
		return
	hin_t = 0.0
	var k: int = fk.kapitel.jetzt()
	var d: Dictionary = main.prog.get_or_add("konzert", {"r": int(main.season)})
	if schon(k) and d.has("zug") and int(d.get("zh", 0)) == 0 and hindernis() == "":
		d["zh"] = 1
		main._send_team(0, "Die Leute rufen nach einer Zugabe! Am Konzertbogen könnt ihr wieder ein großes Konzert geben.")
	if int(d.get("hin", -1)) == k:
		return
	var erst := not d.has("hin")
	d["hin"] = k
	if not erst and not schon(k):
		main._send_team(0, "Am Konzertbogen hängt ein neues Plakat. Die Leute freuen sich auf euch!")


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stand(ph: String, s: float, k: int, st: float, n: int) -> void:
	var war := phase
	phase = ph
	seit = s
	kap = clampi(k, 0, LIEDER.size() - 1)
	stim = st
	schluss = n
	vor_i = 0
	pause = 0.0
	fk.konzertschau.stand(ph, kap)
	fk.inselkonzert.stand(ph, n)
	if headless:
		return
	main.overlay_auffrischen()
	if war == "vorband" and not fk.campfest.laeuft():
		fk.campfest._aufraeumen()
	match ph:
		"einlass":
			leute_kommen(plaetze(12 if main.mobile else 26), bogen_xf(), feuer() + Vector3(-30, 0, 0))
			if main.overlay_kind == "fk_" + str(name):
				main.open_overlay("")
			_sag("Das große Konzert beginnt gleich. Die Leute kommen!")
		"vorband":
			if fk.konzertschau.vor_z == 0:
				fk.campfest._affen_bauen(feuer())
				leute_hin = feuer() + fk.campfest.AFFEN[1][0]
				_sag("Die Vorband ist da. Sie haben fast einen Tag lang geübt.")
			else:
				_sag("%s ist extra aus dem Wald gekommen und spielt für euch!" % fk.konzertschau.vor_name())
		"haupt":
			klatschen()
			leute_hin = bogen_xf()
			_sag("Jetzt spielt ihr! Stell dich auf den Mitspielplatz, nimm ein Instrument oder hör einfach zu.")
		"aus":
			klatschen()
		"":
			main.frage.weg("konzert")
			schau_zeigen(false)
			leute_gehen()
	if ph != "" and leute.is_empty():  # wer mitten im Konzert dazukommt, sieht den vollen Platz
		leute_kommen(plaetze(12 if main.mobile else 26), leute_hin if ph == "vorband" else bogen_xf(), feuer() + Vector3(-30, 0, 0))


func _sag(t: String) -> void:
	if main.local_player and main.local_player.global_position.distance_to(feuer()) < RUF:
		main.notify_local(t)


@rpc("authority", "call_local", "unreliable")
func laune(s: float) -> void:
	stim = s


@rpc("authority", "call_local", "reliable")
func klatschen() -> void:
	if headless:
		return
	main.play_sfx("applaus", leute_mitte() + Vector3(0, 1.5, 0), 0.0)
	for f in leute:
		f.klatsch = 3.5


func an_neuen(id: int) -> void:
	if phase != "":
		if fk.inselkonzert.an:
			fk.inselkonzert.gross.rpc_id(id, true)
		stand.rpc_id(id, phase, seit, kap, stim, schluss)


func feuer() -> Vector3:
	return main._flat(main.FIRE_POS)


func bogen_xf() -> Vector3:
	return main._flat(main.dorf.anker_xf() * Vector3(5.7, 0, 0)) if main.dorf else feuer()


func bogen() -> Vector3:
	return bogen_xf()


# ---------------------------------------------------------------- Publikum

## Freie Plätze im Halbkreis vor der Bühne, auf jedem Rechner dieselben
func plaetze(n: int) -> Array:
	var out := []
	var f := feuer()
	var k := 0
	for r in [6.4, 7.6, 8.8, 10.0, 11.2, 12.4]:
		for i in 17:
			var w: float = PI + (i - 8) * 0.155 * (6.4 / r + 0.35) + (0.05 if int(r) % 2 == 0 else 0.0)
			var p: Vector3 = f + Vector3(cos(w), 0, sin(w)) * r
			if p.distance_to(f + fk.campmusik.TANZ) < 3.1 or fk.campfest.AFFEN.any(func(a): return p.distance_to(f + a[0]) < 1.7) or not _platz_frei(p, 0.5) or out.any(func(q): return q.distance_to(p) < 1.05):
				continue
			k += 1
			out.append(p)
	out.sort_custom(func(a, b): return a.distance_squared_to(bogen_xf()) < b.distance_squared_to(bogen_xf()))
	return out.slice(0, n)


func _platz_frei(p: Vector3, r: float) -> bool:
	return main.lplan.flaeche(p, "", r) == "" and not main.lplan.deko_nah(p, r)


const HUETE := ["", "Hut_pflanzer", "Hut_saeger", "", "Hut_koehler", "Hut_spaeher", "", "Hut_faeller"]


func leute_kommen(orte: Array, blick: Vector3, von: Vector3) -> void:
	for f in leute:
		f.n.queue_free()
	leute.clear()
	leute_hin = blick
	leute_von = von
	for i in orte.size():
		var art: String = ["holz", "affe", "holz", "holz", "affe", "tukan"][i % 6]
		var quer: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, atan2(-(blick - von).z, (blick - von).x))
		var f := FIG.bauen(main, main, art, von + quer * ((i % 5) * 0.8 - 1.6), 0.0, [2, 5, 0, 7, 4, 3, 9, 1][i % 8], HUETE[(i * 3) % 8] if art != "tukan" else "")
		f.n.set_meta("darf_rein", true)
		if art == "affe":
			f.n.scale = Vector3.ONE * 0.85
		f["ziel"] = orte[i]
		f["warte"] = i * 0.45
		f["klatsch"] = 0.0
		f["da"] = false
		f.n.visible = false
		leute.append(f)


func leute_mitte() -> Vector3:
	return leute[0].ziel if not leute.is_empty() else feuer()


func leute_gehen() -> void:
	for i in leute.size():
		leute[i].ziel = leute_von + Vector3(0, 0, (i % 5) * 0.8 - 1.6)
		leute[i].warte = i * 0.2
		leute[i].da = false
		leute[i]["weg"] = true


## Alle bewegen: laufen, wippen, klatschen, bei guter Stimmung Arme hoch
func leute_tick(delta: float, laune_: float, ruhig: bool) -> void:
	if leute.is_empty() or main.local_player == null:
		return
	var weit: bool = main.local_player.global_position.distance_to(leute_mitte()) > 90.0
	var puls: float = main.juke.puls()
	for i in range(leute.size() - 1, -1, -1):
		var f: Dictionary = leute[i]
		if f.warte > 0.0:
			f.warte -= delta
			continue
		var n: Node3D = f.n
		n.visible = not weit and not fk.bandheld.im_weg(n.global_position)
		if not f.da:
			var d: Vector3 = main._flat(f.ziel - n.position)
			if d.length() < 0.12:
				if f.has("weg"):
					n.queue_free()
					leute.remove_at(i)
					continue
				f.da = true
			var vor := n.position
			n.position = main.lplan.geh(f, vor, vor + d, delta * 3.4, delta, true)   # um Häuser herum statt hindurch
			var u := n.position - vor
			if u.length_squared() > 0.000001:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-u.x, -u.z), minf(1.0, delta * 8.0))
			var g := seit * 10.0 + i
			f.k.position.y = absf(sin(g)) * 0.1
			if f.has("bein_l"):
				f.bein_l.rotation.x = -sin(g) * 0.7
				f.bein_r.rotation.x = sin(g) * 0.7
			f.k.rotation = Vector3.ZERO
			f.arm_l.rotation = Vector3(sin(g) * 0.6, 0, 0)
			f.arm_r.rotation = Vector3(-sin(g) * 0.6, 0, 0)
			continue
		if weit:
			continue
		if f.has("bein_l"):
			f.bein_l.rotation.x = 0.0
			f.bein_r.rotation.x = 0.0
		var hin: Vector3 = leute_hin - n.position
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-hin.x, -hin.z), minf(1.0, delta * 5.0))
		_wippen(f, i, puls, delta, laune_, ruhig)


func _wippen(f: Dictionary, i: int, puls: float, delta: float, laune_: float, ruhig: bool) -> void:
	var w := minf(1.0, delta * 12.0)
	var l := 0.12
	var r := 0.12
	var z := 0.12
	if f.klatsch > 0.0:
		f.klatsch -= delta
		var kl := absf(sin(f.klatsch * 14.0 + i))
		l = 1.7
		r = 1.7
		z = -0.15 - 0.3 * (1.0 - kl)
		f.k.position.y = lerpf(f.k.position.y, 0.0, w)
	elif ruhig:
		f.k.position.y = lerpf(f.k.position.y, 0.0, w)
		f.k.rotation.z = lerpf(f.k.rotation.z, 0.04 * sin(seit * 1.3 + i), w)
	else:
		var s := sin(puls * PI + (i % 3) * 0.12)
		f.k.position.y = absf(s) * (0.04 + 0.2 * laune_ * (0.4 + 0.6 * float(i % 2)))
		f.k.rotation.z = s * 0.07
		if laune_ > 0.35 + (i % 5) * 0.12:  # nach und nach gehen die Arme hoch
			l = 2.5 + s * 0.35
			r = 2.5 - s * 0.35
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, l, w)
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, r, w)
	f.arm_l.rotation.z = lerpf(f.arm_l.rotation.z, -z, w)
	f.arm_r.rotation.z = lerpf(f.arm_r.rotation.z, z, w)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	var b: Node3D = bogen_knoten()
	node = Node3D.new()
	node.name = "KonzertPlakat"
	node.position = PLAKAT
	b.add_child(node)
	fk.teil(node, "band7", "KonzertPlakat", Vector3.ZERO)
	for t in [["Großes\nKonzert", 0.2, 34, Color(0.66, 0.16, 0.12)], ["Vorband:\nDrei Affen\nund ein Banjo", -0.22, 19, Color(0.3, 0.17, 0.07)]]:
		fk.schild(node, t[0], Vector3(0, t[1], -0.045), t[2], t[3]).visibility_range_end = 26.0
	node.visible = false
	for i in 5:
		var o := Vector3((i - 2) * 0.95, STERN_Y, -0.05)
		sterne.append({"an": fk.teil(b, "band7", "SternAn", o), "aus": fk.teil(b, "band7", "SternAus", o)})
		sterne[-1].an.visible = false
		sterne[-1].aus.visible = false


const STERN_Y := 2.62


## Der Konzert-Bogen (dorf.gd). Ohne Bild gibt es ihn nicht, dann hängt alles an einem leeren Knoten am selben Ort
func bogen_knoten() -> Node3D:
	var b: Node3D = main.find_child("KonzertBogen", true, false)
	if b == null:
		b = Node3D.new()
		b.name = "KonzertBogen"
		b.position = main.FIRE_POS + Vector3(8.3, 0, 0)
		b.rotation.y = PI / 2
		main.add_child(b)
	return b


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty() or main.juke == null:
		return
	if not node.visible:
		if not offen():
			return
		node.visible = true
	if phase != "":
		seit += delta
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	var voll: int = zahl(stim) if phase in ["haupt", "zugabe", "aus"] else 0
	for i in 5:
		sterne[i].an.visible = i < voll
		sterne[i].aus.visible = i >= voll
	if phase == "":
		if not leute.is_empty() and not (fk.get("bandtour") and fk.bandtour.unterwegs()):
			seit += delta
			var hoert: bool = fk.bandhut.da and main.juke.playing  # Runde 204: Zuhörer vom Mitspielen wippen mit
			leute_tick(delta, 0.45 if hoert else 0.0, not hoert)
		return
	schau_zeigen(main.local_player.global_position.distance_to(feuer()) < 30.0 and main.dorf.modus == "" and fk.campmusik.ich < 0, 560.0, 96.0)
	leute_tick(delta, stim, not main.juke.playing)
	if phase == "vorband":
		_vorband()


## Drei Affen spielen: jeder Ton hüpft, bei den falschen schauen die anderen beiden den Banjo-Affen an
func _vorband() -> void:
	var af: Array = fk.campfest.affen
	if af.size() < 3:
		return
	var t := int((seit - 2.0) * 1000.0)
	var noten := VOR.split(" ")
	while vor_i < noten.size() and t >= vor_i * ACHTEL_MS:
		var n: String = noten[vor_i]
		if t - vor_i * ACHTEL_MS < 400:
			var wo_: Vector3 = af[1].n.position + Vector3(0, 0.9, 0)
			if n == "x":
				fk.campmusik.klinge(0, 61, wo_, -3.0, 500)
				af[1]["x_t"] = seit
			elif n != "-":
				fk.campmusik.klinge(0, fk.campmusik.NOTEN[int(n)], wo_, -4.0, 320)
			if n != "-":
				af[1]["ton_t"] = seit
			if vor_i % 4 == 0 and n != "-" or vor_i % 8 == 6:
				fk.campmusik.klinge(4, 0 if vor_i % 8 == 0 else 1, af[0].n.position, -5.0, 200)
				af[0]["ton_t"] = seit
			if vor_i % 8 == 4 or vor_i > noten.size() - 6:
				fk.campmusik.klinge(4, 4 if vor_i % 8 == 4 else 7, af[2].n.position, -7.0, 200)
				af[2]["ton_t"] = seit
			if vor_i == noten.size() - 1:
				klatschen()
				main.play_sfx("kicher", wo_, -4.0, 1.0)
		vor_i += 1
	for k in 3:
		var f: Dictionary = af[k]
		var st := exp(-(seit - float(f.get("ton_t", -9.0))) * 7.0)
		f.k.position.y = 0.16 * st
		f.arm_l.rotation.x = 1.0 + (0.5 * st if vor_i % 2 == 0 else 0.0)
		f.arm_r.rotation.x = 1.0 + (0.5 * st if vor_i % 2 == 1 else 0.0)
		var x: float = seit - float(af[1].get("x_t", -9.0))
		var schaut_ := 0.8 if x < 1.1 else 0.0
		f.kopf.rotation.y = lerpf(f.kopf.rotation.y, [schaut_, 0.0, -schaut_][k], 0.2)
		f.kopf.rotation.x = lerpf(f.kopf.rotation.x, -0.35 if k == 1 and x < 1.1 else 0.0, 0.2)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var titel_: String = tr((fk.inselkonzert.TEXT if fk.inselkonzert.an else TEXT).get(phase, ""))
	if phase == "vorband":
		titel_ = titel_ % (tr("Drei Affen und ein Banjo") if fk.konzertschau.vor_z == 0 else fk.konzertschau.vor_name())
	schrift(c, titel_, Vector2(18, 34), 24, Color(1.0, 0.95, 0.84), g.x - 36, HORIZONTAL_ALIGNMENT_CENTER)
	var voll: int = zahl(stim) if phase in ["haupt", "zugabe", "aus"] else 0
	for i in 5:
		var m := Vector2(g.x * 0.5 + (i - 2) * 46.0, 66)
		var pk := PackedVector2Array()
		for k in 10:
			pk.append(m + Vector2.from_angle(-PI / 2 + k * PI / 5) * (19.0 if k % 2 == 0 else 8.5))
		c.draw_colored_polygon(pk, Color(1.0, 0.82, 0.3) if i < voll else Color(0.35, 0.25, 0.16))
		pk.append(pk[0])
		c.draw_polyline(pk, Color(0.12, 0.07, 0.03), 2.0)


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.is_visible_in_tree() or phase != "":
		return []
	return ["plakat"] if fk.schaut(node.global_position, 4.6, 0.9) else []


func prompt(_t: Array) -> String:
	return "[E] Das Konzertplakat"


func use(_t: Array) -> void:
	liste = -1
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "DAS GROSSE KONZERT"
	g.hinweis(body, "Heute ist Zugabeabend: ein Fest von früher noch einmal. Schafft ihr mehr Sterne, zählen die neuen." if zugabe_abend() else "In jedem Kapitel gibt es ein neues Fest vor vollem Platz. Danach ruft euch das Publikum alle paar Nächte zur Zugabe.")
	var k: int = thema()
	if liste >= 0:
		var nr_ := liste
		fk.bandheld.lieder_liste("Tipp auf das Lied, das ihr spielen wollt." if main.mobile else "Klick auf das Lied, das ihr spielen wollt.", _programm(k, wunsch)[nr_], func(i):
			wunsch[nr_] = i
			liste = -1
			main._fill_overlay())
		return
	var li := _programm(k, wunsch)
	var alle_lieder: Array = fk.bandheld.lieder()
	var gast: int = fk.konzertschau.vorgruppe(k)
	var ra: GridContainer = g.raster(body)
	var nein := hindernis()
	var txt := tr("Vorband: Drei Affen und ein Banjo") if gast == 0 else tr("Vorgruppe: %s") % tr(fk.musikanten.LEUTE[gast][4])
	txt += "\n" + tr("Zugabe: %s" % tr(fk.karaoke.LIEDER[ZUGABE].t))
	g.kachel(ra, "mu_banjo", g.GOLD, fk.konzertschau.NAMEN[k], txt, [["Alle einladen", nein == "", func(): req_start.rpc_id(1, wunsch[0], wunsch[1])]])
	for i in 2:
		var nr_ := i
		g.kachel(ra, fk.bandheld.lied_bild(alle_lieder[li[i]]), g.GOLD, ["Erstes Lied", "Zweites Lied"][i], tr(alle_lieder[li[i]]), [["Anderes Lied", nein == "", func():
			liste = nr_
			main._fill_overlay()]])
	var alt := ""
	var d: Dictionary = daten().get("s", {})
	for i in LIEDER.size():
		if d.has(str(i)):
			alt += ("\n" if alt != "" else "") + tr("Kapitel %d: [b]%d von 5 Sternen[/b] mit %s" % [i + 1, int(d[str(i)][0]), g.roh(str(d[str(i)][1]))])
	for r in daten().get("alt", {}):
		alt += ("\n" if alt != "" else "") + tr("Runde %d: zusammen %d von 25 Sternen") % [int(r), int(daten().alt[r])]
	g.kachel(ra, "f_pokal", Color(0.95, 0.6, 0.35), "Eure Konzerte", alt if alt != "" else tr("Noch keins. Das erste wird unvergesslich."), [])
	if nein != "":
		g.hinweis(body, nein)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var pl := plaetze(26)
	if pl.size() < 18:
		f.append("konzert nur %d Plätze" % pl.size())
	if _programm(1, [-1, 3]) != [main.juke.SONGS.size() + 1, 3] or _programm(2, [999, -1])[0] != main.juke.SONGS.size() + 2:
		f.append("konzert Programm %s" % str(_programm(1, [-1, 3])))
	for z in VOR.split(" "):
		if not z in ["x", "-"] and int(z) > 7:
			f.append("konzert Vorband Ton " + z)
	if VOR.split(" ").size() * ACHTEL_MS > (VOR_S - 3.0) * 1000.0:
		f.append("konzert Vorband zu lang")
	var zu := 0.1
	for i in 125:
		zu += zuwachs(0.0)
	var mit := 0.1
	for i in 125:
		mit += zuwachs(0.8)
	if zahl(zu) < 3 or zahl(zu) > 4 or zahl(mit) != 5:
		f.append("konzert Sterne %d %d" % [zahl(zu), zahl(mit)])
	var alt = main.prog.get("konzert")
	var war_pause = main.prog.get("bandpause", false)
	main.prog["bandpause"] = false
	main.prog["konzert"] = {"s": {str(fk.kapitel.jetzt()): [4, "A"]}}
	main.prog.konzert["zug"] = "c%d" % main.draussen.klima.tage()
	if hindernis() == "":
		f.append("konzert zweimal am selben Abend")
	main.prog.konzert["zug"] = "c%d" % (main.draussen.klima.tage() - fk.FRISCH)
	if thema() != fk.kapitel.jetzt() or fk.naechte(str(daten().zug)) > 0:
		f.append("konzert Zugabeabend kommt nicht")
	var runde: int = main.season  # Update 196: neue Runde, neue Plakate
	main.prog["konzert"] = {"s": {"0": [4, "A"], "3": [5, "A"]}, "hin": 3}
	main.season = 1
	_neue_runde()
	var bleibt := schon(0)
	main.season = 2
	_neue_runde()
	if not bleibt or schon(0) or schon(3) or int(daten().alt.get("1", 0)) != 9 or int(daten().r) != 2:
		f.append("konzert neue Runde %s" % str(daten()))
	main.season = runde
	main.prog["konzert"] = {}
	if hindernis() != "" and fk.karaoke.phase == "" and not fk.campfest.laeuft() and not (fk.get("bandtour") and fk.bandtour.unterwegs()):
		f.append("konzert geht nicht: " + hindernis())
	f.append_array(_ablauf())
	main.prog["bandpause"] = war_pause
	if alt == null:
		main.prog.erase("konzert")
	else:
		main.prog["konzert"] = alt
	return f


## Ein ganzes Konzert im Schnelldurchlauf: Einlass, Vorband, zwei Lieder, Zugabe, Ende
func _ablauf() -> Array:
	var geld: float = main.money
	var war := []
	kap = 0
	lied_n = 0
	programm = _programm(0, [-1, -1])
	stand.rpc("einlass", 0.0, 0, 0.1, 0)
	for i in 12:
		if war.is_empty() or war[-1] != phase:
			war.append(phase)
		if phase == "":
			break
		seit = 99.0
		pause = 0.01 if pause > 0.0 else 0.0
		if phase in ["haupt", "zugabe"] and pause <= 0.0:
			main.juke.title = "x"
			acc = 2.0
		_host(0.1)
	var f := []
	if war != ["einlass", "vorband", "haupt", "zugabe", "aus", ""] or not schon(0) or lied_n != 2:
		f.append("konzert Ablauf %s, Lieder %d, %s" % [str(war), lied_n, str(daten())])
	f.append_array(_ablauf_laden())
	main.stop_song.rpc()
	fk.campfest.rest = 0.0
	main.money = geld
	return f


## Mitten in jeder Phase speichern und laden: gleiche Phase, gleiches Lied an derselben Stelle
func _ablauf_laden() -> Array:
	var f := []
	for w in [["einlass", 9.0, 0, 0.0], ["vorband", 12.0, 0, 0.0], ["haupt", 40.0, 0, 0.0], ["haupt", 90.0, 1, 0.0], ["haupt", 60.0, 1, 2.0], ["zugabe", 5.0, 2, 0.0], ["aus", 3.0, 2, 0.0]]:
		main.stop_song.rpc()
		programm = [1, 2]
		stand.rpc(w[0], w[1], 0, 0.55, 3)
		lied_n = w[2]
		pause = w[3]
		if w[0] in ["haupt", "zugabe"] and pause <= 0.0:
			var i: int = programm[lied_n] if w[0] == "haupt" else main.juke.SONGS.size() + ZUGABE
			_spiele(i, 8000)
		var lied: String = main.juke.title
		var d: Dictionary = JSON.parse_string(JSON.stringify(sichern()))
		if not main.netzwelt.KOPIE._passt({"konzert_lauf": d}, main.netzwelt.KOPIE.FORM):
			f.append("konzert %s: Kopie für Freunde passt nicht %s" % [w, d])
		main.stop_song.rpc()
		stand.rpc("", 0.0, 0, 0.0, 0)
		lied_n = 0
		programm = [0, 0]
		main.prog["konzert_lauf"] = d
		_host(0.01)
		if phase != w[0] or absf(seit - w[1]) > 0.5 or lied_n != w[2] or absf(pause - w[3]) > 0.1 or absf(stim - 0.55) > 0.01 or programm != [1, 2] \
				or main.juke.title != lied or lied != "" and absi(main.juke.jetzt() - 8000) > 700 or main.prog.has("konzert_lauf"):
			f.append("konzert nach dem Laden: %s statt %s, Lied %s statt %s bei %d" % [[phase, seit, lied_n, pause, stim, programm], w, main.juke.title, lied, main.juke.jetzt()])
	stand.rpc("", 0.0, 0, 0.0, 0)
	return f


func _kamera(von: Vector3, nach: Vector3) -> void:
	var c: Camera3D = main.get_node_or_null("KzKamera")
	if c == null:
		c = Camera3D.new()
		c.name = "KzKamera"
		main.add_child(c)
	c.global_position = von
	c.look_at(nach)
	c.make_current()


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["kz_fenster", func():
		ma.day_time = 0.62
		ma.prog["konzert"] = {"s": {"0": [4, "Adrian und Lotte"]}}
		ma._pose(node.global_position + Vector3(-3.2, -1.75, 0), node.global_position, 0.0)
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["kz_plakat", func():
		ma.open_overlay("")
		_kamera(node.global_position + Vector3(-3.0, 0.4, 1.2), node.global_position)
		await get_tree().create_timer(0.6).timeout])
	ma.shot_posen.append(["kz_vorband", func():
		ma.day_time = 0.7
		ma.prog["konzert"] = {}
		ma._pose(feuer() + Vector3(-2, 0.2, 9), feuer(), 0.0)
		stand("einlass", 0.0, 1, 0.1, 0)
		for l in leute:
			l.n.position = l.ziel
			l.warte = 0.0
		stand("vorband", 0.0, 1, 0.1, 0)
		_kamera(feuer() + Vector3(-6.2, 2.5, -0.6), feuer() + Vector3(-4.3, 0.7, -5.6))
		await get_tree().create_timer(7.0).timeout])
	ma.shot_posen.append(["kz_haupt", func():
		stand("haupt", 0.0, 1, 0.75, 0)
		_spiele(1)
		_kamera(feuer() + Vector3(-12.5, 5.2, 0.8), feuer() + Vector3(3.0, 1.0, -0.3))
		await get_tree().create_timer(9.0).timeout
		stim = 0.75])
	ma.shot_posen.append(["kz_platz", func():
		_kamera(feuer() + Vector3(7.6, 3.6, -1.5), feuer() + Vector3(-9.0, 0.4, 0.5))
		await get_tree().create_timer(0.8).timeout
		stim = 0.75])
