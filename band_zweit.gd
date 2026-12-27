extends Node
## Prüfung zu zweit (Update 198): --host --port=7000 --bandzwei startet nacheinander selbst drei Gäste. Ohne --headless haben alle ein Bild, dann
## wird auch geprüft, was der Gast sieht und worauf er schaut, und es entstehen Bilder (snap_bz_*.png).
## 1 Mia ist von Anfang an da: Lieder, Bühne, neue Bandmitglieder, Instrument, geheime Orte, Stempel, Rekord, Grotte, Schnee-Berg, Konzert.
## 2 Ben kommt mitten im Konzert und im Grotten-Fest dazu.  3 Lena kommt dazu, während Trude mit der Band unterwegs ist (BANDZWEI ...).

const NAMEN := {1: "Mia", 2: "Ben", 3: "Lena"}
const TURM_N := 5
const ZAEHLER := [["maulwurf", "loch", LOCH_N], ["turm", "hn", TURM_N], ["ballonigel", "hn", 4]]
const LOCH_N := 3
## Wohin der Gast an den neuen Orten schaut (Koordinaten des Orts) und von wie weit weg: [Blick, Abstand, wie oft drücken, Pause, Wunsch ohne Bild]
const ORTE := {
	"huhnhaus": [Vector3(0, 2.0, 0), 5.0, 0, 0.5, "still"], "falter": [Vector3(0, 1.3, 0), 2.6, 1, 0.5, "r"], "glas": [Vector3(0, 1.9, 0), 3.4, 1, 0.5, "d"],
	"maulwurf": [Vector3(0, 0.9, 0), 2.2, 5, 1.6, "tipp"], "katapult": [Vector3(0, 1.5, -1.9), 3.0, 1, 0.5, "los"], "ballonigel": [Vector3(1.9, 1.1, -2.0), 2.4, 6, 0.6, "p"],
	"froschchor": [Vector3(0, 1.2, -3.5), 2.4, 1, 0.5, "d"], "nachmacher": [Vector3(0, 1.4, 1.0), 3.0, 0, 0.5, "salto"], "windrad": [Vector3(0, 2.0, 0), 3.0, 0, 0.5, "alle"],
	"schnecken": [Vector3(0, 0.5, 0.6), 4.2, 1, 0.5, "los"], "schaukel": [Vector3(0, 2.0, 1.0), 3.4, 6, 1.2, "s"], "elefant": [Vector3(0, 1.4, 1.4), 4.0, 4, 1.2, "s"],
	"riesenei": [Vector3(0, 1.4, 1.0), 2.8, 3, 2.0, "warm"], "turm": [Vector3(0, 1.2, 0.4), 2.6, 60, 1.1, "s"], "karussell": [Vector3(0, 1.0, 0.8), 4.4, 3, 0.8, "s"],
	"leuchtturm": [Vector3(0, 1.1, 0), 3.0, 1, 0.5, "tipp"], "uboot": [Vector3(0, 0.7, 0.9), 5.2, 1, 0.5, "tipp"], "drache": [Vector3(0.2, 0.9, -1.0), 2.8, 1, 0.5, "tipp"], "klavier": [Vector3(0, 1.7, 2.5), 4.4, 0, 0.5, "tipp"]}

var main: Node
var fk: Node
var ecken: Node
var fehler := []
var rolle := 0                 # Gast
var schritt := ""              # Gast: das soll er gerade tun
var dat := []
var gemacht := {}              # Host: Spieler -> letzter fertiger Schritt
var fertig := 0
var bild_ordner := ""
var headless := DisplayServer.get_name() == "headless"


func _ready() -> void:
	name = "BandZweit"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rolle="):
			rolle = int(a.trim_prefix("--rolle="))
			main.name_edit.text = NAMEN[rolle]
		elif a.begins_with("--bilder="):
			bild_ordner = a.trim_prefix("--bilder=")
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("BANDZWEI %s %s %s" % ["Host" if rolle == 0 else NAMEN[rolle], "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


## Nur wer ein Bild hat, kann etwas sehen
func _sicht(gut: Callable, was: String) -> void:
	if not headless:
		_pruef(gut.call(), "sieht: " + was)


func _bis(was: String, frage: Callable, t := 15.0) -> void:
	while t > 0.0 and not frage.call():
		await _warte(0.2)
		t -= 0.2
	_pruef(frage.call(), was)


func _bis_sicht(was: String, frage: Callable, t := 15.0) -> void:
	if not headless:
		await _bis("sieht: " + was, frage, t)


func _foto(nm: String) -> void:
	if headless or bild_ordner == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(bild_ordner.path_join("snap_bz_%s_%s.png" % [NAMEN.get(rolle, "Host"), nm]))


@rpc("authority", "reliable")
func tu(s: String, d: Array) -> void:
	dat = d
	schritt = s


@rpc("any_peer", "reliable")
func getan(s: String) -> void:
	gemacht[multiplayer.get_remote_sender_id()] = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig += 1


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	fk = main.funktionen
	ecken = main.draussen.ecken
	if rolle == 0:
		await _warte(4.0)
		bild_ordner = OS.get_user_data_dir()
		await _host()
		print("BANDZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		multiplayer.server_disconnected.connect(get_tree().quit)
		get_window().size = Vector2i(640, 360)
		if main.local_player.first_person == false:
			main.local_player.toggle_view()
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.5)
	get_tree().quit()


# ---------------------------------------------------------------- Host

## Startet einen Gast mit eigenem Speicher-Ordner und wartet, bis er wirklich mitspielt. halten läuft so lange in jedem Bild
func _dazu(r: int, halten := Callable()) -> int:
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("bandzwei_%d" % r))
	var a := ["--path", ".", "--", "--bandzwei", "--rolle=%d" % r, "--join=127.0.0.1", "--port=%d" % main.PORT, "--lowq", "--bilder=" + bild_ordner]
	OS.create_process(OS.get_executable_path(), (["--headless"] if headless else ["--rendering-driver", "opengl3", "--resolution", "640x360"]) + a)
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 300000:
		if halten.is_valid():
			halten.call()
		await get_tree().process_frame
		for p in main.players_node.get_children():
			if p.peer_id != 1 and p.player_name == NAMEN[r] and gemacht.get(p.peer_id, "") == "da":
				_pruef(true, "%s ist da" % NAMEN[r])
				return p.peer_id
	_pruef(false, "%s kommt nicht" % NAMEN[r])
	return 0


func _soll(g: int, s: String, d := [], t := 90.0, halten := Callable()) -> void:
	gemacht.erase(g)
	tu.rpc_id(g, s, d)
	while t > 0.0 and gemacht.get(g, "") != s:
		if halten.is_valid():
			halten.call()
		await _warte(0.2)
		t -= 0.2
	if gemacht.get(g, "") != s:
		_pruef(false, "%s hängt bei %s" % [main._pname(g), s])


func _host() -> void:
	main.unlocked_zone = main.MAX_ZONE
	main.day_time = 0.4
	main.season = 2
	main.money = 1.0e6
	main.prog["eck"] = {}
	main.prog["spass169"] = {"da": ["konzert", "bandsuche", "klangholz", "bandtour", "wanderstempel", "trudeband", "waldlieder", "buehne", "karaoke"], "t": -99999.0}
	main.prog["bandpause"] = false
	main.prog["klangholz"] = [4]
	main.prog["lieder"] = [23]
	main.prog["bandheld"] = {}
	for i in 30:
		main.prog.bandheld["Lied %d" % i] = [["Host", 4, 100, 0]]
	main.prog["buehne"] = {"st": 0, "t": 0.0}
	main.prog["museum"] = {"funde": fk.museum.FUNDE.keys()}   # sonst zahlt das Museum bei jedem Ort noch etwas dazu
	main.prog.get_or_add("gebaut", {})["karussell"] = true
	main.prog["bandtour"] = {"l": {}, "n": {"5": 1}}
	main.prog.get_or_add("spaet", {})["trude"] = 1
	main.day_time = 0.4
	await _bis("alle neuen Orte sind verteilt", func(): return _platz("leuchtturm") >= 0 and main.season == ecken._runde, 40.0)
	var t := 0.0
	while t < 60.0 and [3, 4, 5].any(func(k): return fk.bandsuche.haus_pos(k) == Vector3.INF):
		fk.bandsuche.such_t = 99.0
		await _warte(0.2)
		t += 0.2
	if _platz("maulwurf") >= 0:
		ecken.dinge[_platz("maulwurf")].loch = LOCH_N   # hier hat vorher schon jemand gespielt
	if _platz("turm") >= 0:
		ecken.dinge[_platz("turm")].hn = TURM_N
	fk.waldlieder.warte = 9999.0
	if "--sim" in OS.get_cmdline_user_args():
		_sim()
		return
	var g: int = await _dazu(1)
	if g == 0:
		return
	await _probe(g)
	return
	await _lieder(g)
	await _leute(g)
	await _wunsch(g)
	await _entdeckungen(g)
	await _instrument(g)
	await _orte(g)
	await _stempel(g)
	await _rekord(g)
	await _berg(g)
	await _konzert(g)
	await _tour(g)


## Runde 204: Wunsch-Abend und Trinkgeld. Der Gast sucht sich den zweiten Wunsch aus und spielt ihn
func _wunsch(g: int) -> void:
	main.prog.spass169.da.append("wunschabend")
	main.day_time = 0.76
	main.sync_time.rpc(main.day_time, main.zeit())
	main.stop_song.rpc()
	fk.wunschabend.beginnen(fk.campleute.nacht())
	var l: Array = fk.wunschabend.wuensche()
	_pruef(l.size() == 3, "drei Gäste wünschen sich etwas")
	if l.size() != 3:
		return
	var geld: float = main.money
	await _soll(g, "wunsch", [int(l[1][0]), str(l[1][1])])
	_pruef(fk.wunschabend.da_liste() == [int(l[1][0])] and int(fk.wunschabend.daten().froh) == 1, "das Geschenk steht: %s" % [fk.wunschabend.daten()])
	var trink: float = fk.preis(fk.bandhut.wert(0.9, main.MAX_ZONE, 0, 0, 1)) * main.draussen.insel.runde.tempo()   # ein Ziel für heute kann dazukommen
	_pruef(fk.heute_n(g, "bandhut") == 1 and main.money - geld >= trink * 0.95 and main.money - geld < trink * 1.9, "Trinkgeld genau einmal (%.2f)" % ((main.money - geld) / trink))
	fk.bandheld.weg(g)
	main.stop_song.rpc()
	main.day_time = 0.4
	main.sync_time.rpc(main.day_time, main.zeit())


## Runde 204: was der Gast an den drei neuen Entdeckungen tut, kommt beim Gastgeber an
func _entdeckungen(g: int) -> void:
	var sp: Node = main.draussen.spaet
	await _soll(g, "kalle", [], 30.0)
	await _bis("Kalle hat die Farbe vom Gast", func(): return sp.dinge[15].folge == [1] or 1 in sp.dinge[15].folge, 5.0)
	await _soll(g, "vogel", [], 30.0)
	await _soll(g, "hannes", [], 30.0)
	_pruef(Time.get_ticks_msec() < sp.dinge[124].oben[2], "der Gast hat an Hannes gezogen")


func _platz(art: String) -> int:
	for n in ecken.dinge:
		if n.art == art:
			return n.z
	return -1


func _lieder(g: int) -> void:
	main.prog["buehne"] = {"st": 0, "t": 600.0}
	await _bis("Fritz baut das erste Teil an", func(): return fk.buehne.stufe() == 1)
	await _soll(g, "buehne1")
	main.prog["buehne"] = {"st": 5, "t": 600.0}
	await _bis("die Bühne ist fertig", func(): return fk.buehne.stufe() == 6)
	main.stop_song.rpc()
	await _soll(g, "feuer")
	fk.waldlieder.warte = 0.0
	await _bis("Mia bringt der Band ein Lied", func(): return fk.waldlieder.gebracht() == [23], 40.0)
	await _soll(g, "lied", [fk.waldlieder.titel(23)])


func _leute(g: int) -> void:
	fk.waldlieder.warte = 99999.0
	main.prog["lieder"] = [23, 1, 2]   # Olli fragt erst ab drei Liedern
	main._send_team(0, "")
	main.day_time = 0.95
	main.sync_time.rpc(main.day_time, main.zeit())
	main.inv[g].erase("honig")
	for k in [3, 4, 5]:
		var geld: float = main.money
		await _soll(g, "leute", [k])
		await _bis("%s ist in der Band" % fk.bandsuche.LEUTE[k].name, func(): return fk.bandsuche.daten().get("da", []).count(k) == 1)
		_einmal(main.money - geld, fk.preis(fk.bandsuche.PREIS), fk.bandsuche.LEUTE[k].name)
	_pruef(int(main.inv[g].get("honig", 0)) == 1, "Basti nimmt nur ein Glas Honig")
	main.day_time = 0.4


func _instrument(g: int) -> void:
	for w in [15, 104]:
		await _soll(g, "instrument", [w])
		_pruef(fk.bandheld.wer.get(g, [0])[0] == w, "Mia spielt %s" % fk.bandheld.instrumente()[w][0])
		await _soll(g, "spielen")
		await _soll(g, "leg hin")
		_pruef(not fk.bandheld.wer.has(g), "Mia legt es wieder hin")


## Mia geht allein zu allen neuen Orten, der Gastgeber bleibt im Camp
func _orte(g: int) -> void:
	var kurz: bool = "--ohneorte" in OS.get_cmdline_user_args()   # mit Bild auf langsamen Rechnern: nur Band, Konzert und Tour
	var arten: Array = [] if kurz else ecken.NEU + ["leuchtturm", "uboot"]
	for art in arten:
		await _ein_ort(g, art)
	main.season = 3   # neue Runde: andere große Orte
	main._send_team(0, "")
	await _bis("Runde 3 hat neue Orte", func(): return _platz("drache") >= 0 and _platz("klavier") >= 0, 20.0)
	await _warte(8.0)   # ein paar besondere Orte fangen in der neuen Runde erst nach Sekunden wieder von vorne an
	for art in [] if kurz else ["drache", "klavier"]:
		await _ein_ort(g, art)
	for art in ecken.NEU:   # für alle, die später kommen
		if _platz(art) >= 0:
			ecken.daten().f[str(_platz(art))] = 2


func _ein_ort(g: int, art: String) -> void:
	var i := _platz(art)
	if i < 0:
		print("BANDZWEI Host nicht geprüft: %s hat in dieser Welt keinen Platz" % art)
		return
	var soll: float = ecken.LOHN * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	var geld: float = main.money
	await _soll(g, "ort", [i, art])
	await _bis("%s in Zone %d entdeckt" % [art, ecken.ort(i).z], func(): return ecken.stand_von(i) == 2, 5.0)
	var plus: float = main.money - geld
	_einmal(plus, soll, art)


## Dazwischen kann noch eine Überraschung aus quatsch.gd kommen (immer zwölf Stämme) oder eine Tagesaufgabe der Zunft (25 oder 50)
func _einmal(plus: float, soll: float, was: String) -> void:
	var stamm: float = main.zone_value(main.unlocked_zone) * main.lohn_mult()
	var gut := false
	for q in [0.0, 12.0]:
		for u in [0.0, 25.0, 50.0]:
			gut = gut or absf(plus - (q + u) * stamm - soll) < soll * 0.1
	_pruef(gut, "%s: genau einmal belohnt (%.2f)" % [was, plus / soll])


func _stempel(g: int) -> void:
	var i := _platz("turm")   # in Runde 3 fehlt manchmal eine Art, dann nimmt Mila den großen Ort
	if i < 0:
		i = _platz("drache")
	ecken.daten().f[str(i)] = 2
	ecken.daten().get_or_add("w", {})[str(i)] = -1
	main.prog["wanderst"] = {"n": 4, "p": [], "r": 3}
	for j in ecken.dinge.size():   # ein Ort bleibt unbekannt
		if ecken.stand_von(j) == 0:
			ecken.daten().f[str(j)] = 2
	ecken.daten().f["7"] = 0
	main.sync_prog.rpc(main.prog)
	var geld: float = main.money
	await _soll(g, "stempel", [i])
	_pruef(fk.wanderstempel.zahl() == 5 and fk.wanderstempel.daten().p == [i], "ein Stempel, auch wenn man dreimal drückt")
	_einmal(main.money - geld, fk.preis(fk.wanderstempel.LOHN), "Wanderstab")
	_pruef(ecken.stand_von(7) == 1, "Mila zeigt den letzten unbekannten Ort")


func _rekord(g: int) -> void:
	await _bis("Karussell steht", func(): return fk.karussell.node != null and fk.karussell.steht(), 30.0)
	main.prog.erase("spassrek")
	var geld: float = main.money
	await _soll(g, "karussell")
	await _bis("Rekord zählt", func(): return fk.spassrekorde.rekord("karussell") >= 15)
	_pruef(main.prog.get("spassrek", {}).get("karussell", [0, ""])[1] == "Mia", "Mia steht auf der Tafel")
	_einmal(main.money - geld, fk.preis(6.0), "Bronze")
	await _soll(g, "tafel", [fk.spassrekorde.rekord("karussell")])


func _berg(g: int) -> void:
	await _soll(g, "berg")
	_pruef(int(main.inv[g].get("eiskristall", 0)) == 1, "Mammut-Dame: ein Eiskristall, auch beim zweiten Klopfen")
	main.prog.erase("grotte_lied")
	for k in 2:
		var ding: String = main.ETAGEN[k].rare
		var vor: int = int(main.inv[g].get(ding, 0))
		await _soll(g, "grotte", [k, main.minen2.grotten.melodie(k)])
		await _soll(g, "grotte", [k, main.minen2.grotten.melodie(k), true])
		_pruef(int(main.inv[g].get(ding, 0)) == vor + 1, "Grotte %d: ein %s, auch beim zweiten Mal" % [k, ding])


## Mia lädt ein, der Gastgeber spielt Tuba mit, Ben kommt mitten hinein
func _konzert(g: int) -> void:
	var kz: Node = fk.konzert
	main.prog["konzert"] = {"r": 3, "hin": 4}
	main.stop_song.rpc()
	await _warte(1.0)
	var geld: float = main.money
	await _soll(g, "plakat")
	_pruef(kz.phase == "einlass" and kz.programm[0] == fk.bandheld.FEST, "Mia lädt ein und sucht das Lied aus dem Wald aus: %s %s" % [kz.phase, kz.programm])
	await _soll(g, "einlass")
	kz.seit = 99.0
	await _bis("Vorgruppe aus dem Wald", func(): return kz.phase == "vorband" and fk.konzertschau.vor_z == 23)
	await _soll(g, "vorgruppe", [23])
	kz.seit = 99.0
	await _bis("Hauptkonzert", func(): return kz.phase == "haupt")
	main.local_player.global_position = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
	_pruef(fk.bandheld.platz_geben(1, 15, 0, -1, false), "Gastgeber spielt Tuba mit")
	await _soll(g, "haupt", [fk.waldlieder.titel(23)])
	fk.bandtour.mit = []
	for a in ZAEHLER:
		if _platz(a[0]) >= 0:
			ecken.dinge[_platz(a[0])].set(a[1], a[2])
	var grotten: Node = main.minen2.grotten
	var b: int = await _dazu(2, func():
		kz.lied_n = 0
		kz.stim = 0.6
		grotten.raum[0].fest = Time.get_ticks_msec() + 200000)
	if b != 0:
		grotten.raum[0].fest = Time.get_ticks_msec() + 200000
		await _soll(b, "spaet", [23, fk.waldlieder.titel(23), fk.spassrekorde.rekord("karussell")])
		for a in ZAEHLER:
			if _platz(a[0]) >= 0:
				await _soll(b, "zähler", [_platz(a[0]), a[2]])
		await _soll(b, "weg")
	fk.bandheld.weg(1)
	main.stop_song.rpc()
	kz.lied_n = 1
	kz.pause = 0.0
	await _bis("Konzert ist geschafft", func(): return kz.phase == "zugabe", 20.0)
	var nah: int = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(kz.bogen()) < kz.WEIT).size()
	var je: float = fk.preis(8.0 + 2.0 * kz.schluss)
	_pruef(kz.schon(4), "Konzert steht im Buch")
	_einmal(main.money - geld, je * nah, "Münzen für %d Leute" % nah)
	await _soll(g, "zugabe")
	main.stop_song.rpc()
	await _bis("Konzert zu Ende", func(): return kz.phase == "aus", 20.0)
	kz.seit = 99.0
	await _bis("Platz ist leer", func(): return kz.phase == "")
	await _soll(g, "danach")


## Mia schickt die Band los und fährt hinten mit, der Gastgeber auch. Lena kommt dazu und findet noch Platz auf Trude
func _tour(g: int) -> void:
	var bt: Node = fk.bandtour
	fk.campfest.rest = 0.0
	await _warte(1.0)
	await _soll(g, "wagen")
	_pruef(bt.phase == "laden" and fk.trudeband.dabei(), "Mia schickt die Band los, Trude kommt mit: %s" % bt.phase)
	bt.seit = 0.0
	main.local_player.global_position = bt.wagen_ort() + Vector3(2, 0.3, 2)
	bt.req_mit(true)
	await _soll(g, "auf")
	_pruef(bt.mit == [1, g], "zwei sitzen hinten am Wagen %s" % [bt.mit])
	bt.seit = 99.0
	await _bis("die Band fährt", func(): return bt.phase == "hin")
	var l: int = await _dazu(3, func(): bt.seit = minf(bt.seit, bt.dauer * 0.4))
	if l != 0:
		bt.stand.rpc("hin", 5, bt.dauer * 0.4, bt.mit)
		await _soll(l, "auf trude", [bt.strecke, bt.buehnen_ort(5).origin], 90.0, func():   # langsame Rechner brauchen länger, der Wagen wartet so lange
			if bt.phase == "hin" and bt.seit > bt.dauer * 0.4 + 6.0:
				bt.stand.rpc("hin", 5, bt.dauer * 0.4, bt.mit))
		_pruef(bt.mit == [1, g, l], "Lena reitet auf Trude %s" % [bt.mit])
		await _soll(g, "auf trude sehen", [l])
	bt.stand.rpc("hin", 5, bt.dauer - 0.5, bt.mit)
	await _bis("angekommen", func(): return bt.phase == "spielt")
	_pruef(bt.mit.is_empty(), "alle sind abgestiegen")
	main.local_player.global_position = bt.buehnen_ort(5) * Vector3(-5.5, 0.4, -1.0)
	var geld: float = main.money
	await _soll(g, "spielt")
	if l != 0:
		await _soll(l, "spielt")
	main.stop_song.rpc()
	bt.lied_n = 2
	bt.pause = 0.1
	await _bis("Auftritt fertig", func(): return bt.phase == "packen")
	var nah: int = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(bt.buehnen_ort(5).origin) < 40.0).size()
	var plus: float = main.money - geld
	_pruef(nah == main.players_node.get_child_count() and plus > 0.0 and plus < 1.5 * nah * fk.preis(bt.LOHN + 6.0), "Kasse für %d Leute einmal: %.0f" % [nah, plus])
	bt.stand.rpc("zurueck", 5, bt.dauer - 0.5, [])
	await _bis("wieder daheim", func(): return bt.phase == "")
	await _soll(g, "daheim")
	if l != 0:
		await _soll(l, "weg")
	await _soll(g, "weg")
	await _bis("beide sind fertig", func(): return fertig == (3 if l != 0 else 2), 20.0)


# ---------------------------------------------------------------- Gast

func _gast() -> void:
	await _warte(1.0)
	getan.rpc_id(1, "da")
	while true:
		var t := 0.0
		while schritt == "" and t < 400.0:
			await _warte(0.1)
			t += 0.1
		if schritt == "":
			_pruef(false, "Gastgeber meldet sich nicht")
			return
		var s := schritt
		schritt = ""
		if s != "weg":
			await call("_g_" + s.replace(" ", "_").replace("ä", "ae"))
		getan.rpc_id(1, s)
		if s == "weg":
			return


## Hinstellen, hinschauen
func _hin(ort: Vector3, blick: Vector3) -> void:
	main.open_overlay("")
	var d: Vector3 = main._flat(blick - ort)
	main._pose(ort, blick, atan2(blick.y - ort.y - 1.6, maxf(0.5, d.length())))
	main.local_player.velocity = Vector3.ZERO
	await _warte(1.0)


func _am_feuer(weg: Vector3) -> void:
	await _hin(main._flat(main.FIRE_POS) + weg + Vector3(0, 0.3, 0), fk.konzert.bogen() + Vector3(0, 3.0, 0))


func _g_buehne1() -> void:
	await _am_feuer(Vector3(-4, 0, 2))
	_pruef(fk.buehne.stufe() == 1, "erstes Teil der Bühne ist angekommen")
	await _bis_sicht("Lichterketten", func(): return fk.buehne.da_n == 1 and not fk.buehne.ketten.is_empty())


func _g_feuer() -> void:
	await _bis("die Bühne ist fertig", func(): return fk.buehne.stufe() == 6)
	await _bis_sicht("Vorhang, Nebel und großer Stern", func(): return fk.buehne.da_n == 6 and fk.buehne.stern != null and fk.buehne.haelften.size() == 2 and fk.buehne.nebel.size() == 2)
	_trommeln()
	await _bis_sicht("Köcher am Rücken", func(): return main.local_player.model.get_node_or_null("Notenkoecher") != null)


func _trommeln() -> void:
	_sicht(func(): return main.band.drum.get_child(0).get_surface_override_material_count() > 0 and range(main.band.drum.get_child(0).get_surface_override_material_count()).any(func(k): return main.band.drum.get_child(0).get_surface_override_material(k) != null), "goldene Trommeln")


func _g_lied() -> void:
	await _bis("kennt das neue Lied", func(): return fk.waldlieder.gebracht() == [23] and fk.bandheld.lieder().size() == fk.bandheld.FEST + 1)
	await _bis("hört das neue Lied", func(): return main.juke.playing and main.juke.title == dat[0])
	await _bis_sicht("Notenblatt an der Leine", func(): return fk.waldlieder.blaetter.has(23) and fk.waldlieder.blaetter[23].n.position.distance_to(fk.waldlieder.platz_von(0)) < 0.05)
	await _bis_sicht("der Köcher ist weg", func(): return main.local_player.model.get_node_or_null("Notenkoecher") == null)
	await _foto("lied")


func _g_leute() -> void:
	var bs: Node = fk.bandsuche
	var k: int = dat[0]
	var h: Vector3 = bs.haus_pos(k)
	var o: Array = bs.ort(k)
	var vorn: Vector3 = h + Basis(Vector3.UP, float(o[2])) * Vector3(0.2, 0.2, -4.6)
	await _hin(vorn, h + Vector3(0, 1.2, 0))
	await _bis_sicht("Haus von %s" % bs.LEUTE[k].name, func(): return bs.da.has(k) and bs.da[k].f.n.visible)
	if headless:
		if k == 5:
			bs.req_dazu.rpc_id(1, 5)
			await _warte(1.0)
			_honig()
			await _warte(1.0)
		for i in 3:
			bs.req_dazu.rpc_id(1, k)
		await _bis("%s kommt mit" % bs.LEUTE[k].name, func(): return bs.dabei(k))
		return
	if k == 4:
		await _bis("Frieda traut sich herunter", func(): return bs.zahm, 40.0)
		await _warte(2.5)
	var f: Vector3 = bs.da[k].f.n.global_position
	await _hin(main._flat(f + (vorn - f).normalized() * 2.4) + Vector3(0, 0.2, 0), f + Vector3(0, 0.9, 0))
	var t: Array = bs.target(main.local_player.global_position)
	_pruef(not t.is_empty(), "%s ansprechen: %s" % [bs.LEUTE[k].name, t])
	await _foto("leute%d" % k)
	if not t.is_empty():
		bs.use(t)
		await _warte(0.6)
	if k == 3:
		if bs.raten.is_empty():
			bs._ratefrage(true)
		for i in 3:
			bs.rate(int(bs.raten[0]))
	elif k == 4:
		bs.req_dazu.rpc_id(1, 4)
	else:
		bs.req_dazu.rpc_id(1, 5)
		await _warte(1.0)
		_pruef(not bs.dabei(5), "ohne Honig kommt Basti nicht mit")
		_honig()
		await _warte(1.0)
	for i in 3:
		bs.req_dazu.rpc_id(1, k)
	await _bis("%s kommt mit" % bs.LEUTE[k].name, func(): return bs.dabei(k))
	await _bis("%s steht auf der Bühne" % bs.LEUTE[k].name, func(): return bs.oben.size() > k and not bs.oben[k].is_empty())
	main.open_overlay("")


@rpc("any_peer", "reliable")
func gib_honig() -> void:
	main._give(multiplayer.get_remote_sender_id(), "honig", 2)


func _honig() -> void:
	gib_honig.rpc_id(1)


func _g_wunsch() -> void:
	var wa: Node = fk.wunschabend
	await _am_feuer(Vector3(-6, 0, 1))
	await _bis("der Wunsch-Abend ist angekommen", func(): return wa.aktiv() and wa.wer_will(dat[1]) == wa.GAESTE[dat[0]][1])
	await _bis_sicht("drei Gäste mit Schildern", func(): return wa.gaeste.size() == 3 and wa.gaeste.all(func(x): return x.da and x.schild.visible), 25.0)
	await _foto("wunsch")
	if not headless:
		var o: Vector3 = wa.gaeste[1].f.n.global_position
		await _hin(o + Vector3(-2.2, 0.3, 0.3), o + Vector3(0, 1.4, 0))
		_pruef(wa.target(o) == ["gast", dat[0]] and main.tr(dat[1]) in wa.prompt(["gast", dat[0]]), "[E] geht auf %s" % [wa.target(o)])
	await _am_feuer(Vector3(-2, 0, 1))
	wa.use(["gast", dat[0]])
	_pruef(main.overlay.visible and str(fk.bandheld.lieder()[fk.bandheld.wahl]) == dat[1], "das Fenster zeigt sein Lied")
	await _warte(1.0)
	main.open_overlay("")
	fk.bandheld.req_platz.rpc_id(1, 0, 0, fk.bandheld.wahl, false)
	await _bis("das gewünschte Lied läuft", func(): return main.juke.playing and main.juke.title == dat[1], 20.0)
	await _bis_sicht("der Hut steht vor der Bühne", func(): return fk.bandhut.hut != null and fk.bandhut.hut.is_visible_in_tree())
	await _warte(2.0)
	fk.bandheld.req_ergebnis.rpc_id(1, 90, 100, 20, 900, true)
	await _bis("das Geschenk ist angekommen", func(): return wa.da_liste() == [dat[0]] and wa.wer_will(dat[1]) == "", 6.0)
	await _bis_sicht("das Geschenk steht am Bogen, das Schild ist weg", func(): return wa.dinge.has(dat[0]) and wa.gaeste.size() == 3 and not wa.gaeste[1].schild.visible)
	wa.req.rpc_id(1, "stups", dat[0])
	await _bis_sicht("das Geschenk tanzt nach dem Anstupsen", func(): return wa.dinge[dat[0]].t > 0.0, 5.0)
	await _foto("wunsch_danach")


func _g_kalle() -> void:
	var k: Node = main.draussen.spaet.dinge[15]
	var o: Vector3 = k.welt(k.P(k.TRITTE[1], k.TRITT_R))
	await _hin(o + Vector3(0, 0.4, 0), k.mitte() + Vector3(0, 3, 0))
	await _bis("Kalle nimmt die Farbe an", func(): return 1 in k.folge, 8.0)
	await _foto("kalle")


func _g_vogel() -> void:
	var v: Node = main.draussen.spaet.dinge[118]
	await _hin(v.welt(Vector3(v.RAD.x - 2.6, 0.4, v.RAD.z)), v.welt(v.RAD))   # neben dem Rad: im Rad meldet physik() das echte Tempo
	for i in 8:
		main.draussen.spaet.req.rpc_id(1, 118, "lauf", 40)
		await _warte(0.4)
	await _bis("der Flattervogel kommt in Schwung", func(): return v.schwung > 0.05, 6.0)
	await _foto("vogel")


func _g_hannes() -> void:
	var h: Node = main.draussen.spaet.dinge[124]
	var o: Vector3 = h._punkt(2)
	await _hin(h.welt(Vector3(h.SEILE[2][1], 0.4, h.SEIL_Z - 2.0)), o)
	if not headless:
		_pruef(h.target() == ["zug", 2], "[E] geht auf das gelbe Seil: %s" % [h.target()])
	h.use(["zug", 2])
	await _bis("das Bein ist oben", func(): return Time.get_ticks_msec() < h.oben[2], 5.0)
	await _foto("hannes")


func _g_instrument() -> void:
	await _hin(main.dorf.spot_pos() + Vector3(0, 0.3, 0), fk.konzert.bogen() + Vector3(0, 1.5, 0))
	_pruef(fk.bandheld.instrumente().has(dat[0]), "Instrument %d steht zur Wahl" % dat[0])
	fk.bandheld.req_platz.rpc_id(1, dat[0], 0, -1, false)
	await _bis("hat das Instrument", func(): return fk.bandheld.wer.get(main._my_id(), [0])[0] == dat[0])


func _g_spielen() -> void:
	var bh: Node = fk.bandheld
	if headless:
		return
	await _bis("sieht: die eigene Bahn", func(): return bh.spiele and bh.bahnen.has(main._my_id()), 20.0)
	await _bis("hört die Band", func(): return main.juke.playing and main.juke.jetzt() > 0, 20.0)
	await _warte(4.0)
	await _foto("instrument%d" % bh.wer.get(main._my_id(), [0])[0])


func _g_leg_hin() -> void:
	fk.bandheld.req_weg.rpc_id(1)
	await _bis("hat die Hände frei", func(): return not fk.bandheld.wer.has(main._my_id()) and not fk.bandheld.spiele)


## Ein geheimer Ort: hinstellen, hinschauen und so oft [E] drücken, wie es braucht
func _g_ort() -> void:
	var i: int = dat[0]
	await _bis("%s steht auch hier auf Platz %d" % [dat[1], i], func(): return i < ecken.dinge.size() and ecken.dinge[i].art == dat[1])
	if ecken.dinge[i].art != dat[1]:
		return
	var n: Node = ecken.dinge[i]
	var e: Array = ORTE[dat[1]]
	var blick: Vector3 = e[0]
	if dat[1] == "maulwurf":
		await _bis("kennt das Loch vom Maulwurf", func(): return n.loch == LOCH_N, 4.0)
		blick += n.LOCH[n.loch]
	await _hin(n.welt(blick * Vector3(1, 0, 1) - Vector3(0, -0.4, e[1])), n.welt(blick))
	if headless:
		await _ohne_bild(n, e)
		return
	await _bis("sieht: %s" % dat[1], func(): return n.node != null, 20.0)
	if n.node == null:
		return
	if dat[1] == "turm":
		await _bis("sieht: %d Steine, die schon liegen" % TURM_N, func(): return n.n == TURM_N, 4.0)
	await _warte(0.8)
	match dat[1]:
		"nachmacher":
			for j in 3:
				main.local_player.global_position.y += 0.9
				await _warte(1.1)
		"windrad":
			n.v.fill(10.0)
		"klavier":
			for j in 9:
				main.local_player.global_position = n.welt(n.WO + Vector3(4.8 - 0.8 * j, 0.45, -0.5))
				await _warte(0.25)
	var gedrueckt := 0
	var leer := 0
	while gedrueckt < int(e[2]) and leer < 100 and ecken.stand_von(i) != 2:
		if dat[1] == "maulwurf" and n.hoch > 0.8:
			blick = n.LOCH[n.loch] + e[0]
			await _hin(n.welt(blick * Vector3(1, 0, 1) - Vector3(0, -0.4, e[1])), n.welt(blick))
		if dat[1] == "katapult" and absf(n._x_bei(n.ph + (n.T + 0.12) * 1.5)) > 0.25:
			await get_tree().process_frame
			continue
		var t: Array = ecken.target(main.local_player.global_position)
		if t.is_empty() or t[2] != i:
			leer += 1
			await _warte(0.25)
			continue
		ecken.use(t)
		gedrueckt += 1
		await _warte(e[3])
	_pruef(int(e[2]) == 0 or gedrueckt > 0, "%s: [E] geht, %d Mal gedrückt" % [dat[1], gedrueckt])
	await _bis("%s ist auch hier entdeckt" % dat[1], func(): return ecken.stand_von(i) == 2, 30.0)
	await _warte(1.5)
	await _foto(dat[1])


func _ohne_bild(n: Node, e: Array) -> void:
	for j in maxi(1, int(e[2])):
		if ecken.stand_von(n.z) == 2:
			break
		await _warte(maxf(e[3], 2.4 if n.art == "maulwurf" else 0.8))   # ohne Bild kommt das neue Loch nur alle zwei Sekunden an
		n.will(e[4], n.loch if n.art == "maulwurf" else 1536 if n.art == "katapult" else 0)
	if n.art == "schnecken":
		await _warte(9.6)
		n.will("ziel", 0)
	await _bis("%s ist auch hier entdeckt" % n.art, func(): return ecken.stand_von(n.z) == 2, 5.0)


func _g_stempel() -> void:
	var ws: Node = fk.wanderstempel
	var i: int = dat[0]
	var x: Transform3D = ws._xf(i)
	await _hin(x * Vector3(0, 0.3, -2.6), x * ws.BUCH)
	if not headless:
		await _bis("sieht: Milas Pult", func(): return ws.pulte.has(i))
		await _warte(0.5)
		var t: Array = ws.target(main.local_player.global_position)
		_pruef(t == ["stempel", i], "Mila ansprechen %s" % [t])
	for j in 3:
		ws.req.rpc_id(1, i)
	await _bis("fünf Stempel", func(): return ws.zahl() == 5 and ws.hat(i))
	await _bis_sicht("Mila kommt heraus", func(): return ws.pulte[i].t < ws.DAUER and ws.pulte[i].m.visible)
	await _bis_sicht("Wanderstab am Rücken", func(): return main.local_player.model.get_node_or_null("Wanderstab") != null)
	await _warte(1.5)
	await _foto("stempel")
	_pruef(ws.target(main.local_player.global_position).is_empty(), "derselbe Ort geht nur einmal")
	_pruef(ecken.stand_von(7) == 1, "neues Fragezeichen auf der Karte")


func _g_karussell() -> void:
	var k: Node = fk.karussell
	await _bis("Karussell steht auch hier", func(): return k.node != null and k.steht(), 30.0)
	main.local_player.global_position = k.welt(k.ausstieg(0))
	await _warte(1.0)
	k.req.rpc_id(1, "rein", 0)
	await _bis("sitzt auf dem Kapi", func(): return k.gaeste.has(main._my_id()))
	for i in 46:
		if k.tempo < 0.93 or i < 8:
			k.req.rpc_id(1, "schub", 0)
		await _warte(0.5)
	await _foto("karussell")
	k.req.rpc_id(1, "raus", 0)
	await _bis("ist abgestiegen", func(): return not k.gaeste.has(main._my_id()))


func _g_tafel() -> void:
	await _bis("der Rekord steht auch hier: %d" % dat[0], func(): return fk.spassrekorde.rekord("karussell") == dat[0])
	await _bis_sicht("die Tafel mit dem Rekord", func(): return fk.spassrekorde.tafeln.get("karussell", {"stand": ""}).stand == str(main.prog.spassrek.karussell))


func _g_berg() -> void:
	var sb: Node = main.schneeberg
	await _hin(sb.eis_pos() + Vector3(0, 0.3, 0), sb.eis_pos() + Vector3(0, 1.6, 0))
	_pruef(sb.target(sb.eis_pos()) == ["c3", sb, "eis"], "kann ans Eis klopfen")
	await _warte(1.0)
	sb.use(["c3", sb, "eis"])
	await _bis("hat den Eiskristall in der Tasche", func(): return int(main.my_inv.get("eiskristall", 0)) == 1)
	await _bis_sicht("Mammut-Dame ist wach", func(): return sb.auf.visible and not sb.zu.visible)
	await _foto("mammut")
	sb.use(["c3", sb, "eis"])
	await _hin(sb.glocke_pos() + Vector3(0, 0.3, 0), sb.glocke_pos() + Vector3(0, 1.6, 0))
	await _warte(1.0)
	sb.use(["c3", sb, "glocke"])
	await _bis_sicht("Gipfelglocke schwingt", func(): return sb.schwung > 0.1)


func _g_grotte() -> void:
	var w: Node = main.minen2.grotten
	var k: int = dat[0]
	await _hin(w.hoer_pos(k) + Vector3(0, 0.3, 0), main.minen2.grotte(k) + Vector3(0, 1.6, 0))
	_pruef(w.target(w.hoer_pos(k)) == ["c3", w, "hoeren", k], "Hörstein %d" % k)
	await _warte(1.5)
	w.raum[k].fest = 0
	w.use(["c3", w, "hoeren", k])
	await _warte(3.4)
	for i in dat[1]:
		await _hin(w.ton_pos(k, i) + Vector3(0, 0.3, 0), main.minen2.grotte(k) + Vector3(0, 1.6, 0))
		w.use(["c3", w, "ton", k, i])
		await _warte(0.8)
	await _bis("die Grotte %d wacht auf" % k, func(): return int(w.raum[k].fest) > Time.get_ticks_msec())
	await _warte(1.5)
	if dat.size() < 3:
		await _hin(main.minen2.grotte(k) + Vector3(0, 0.3, 7.0), main.minen2.grotte(k) + Vector3(0, 1.7, -9.0))
		await _foto("grotte%d" % k)


func _g_plakat() -> void:
	var kz: Node = fk.konzert
	var o: Vector3 = main.dorf.anker_xf() * Vector3(4.6, 0.3, 3.2)
	await _hin(kz.node.global_position + Vector3(-3.2, -1.75, 0) if kz.node else o, kz.node.global_position if kz.node else o + Vector3.RIGHT)
	_pruef(fk.konzertschau.vorgruppe(fk.kapitel.jetzt()) == 23, "Vorgruppe steht auf dem Plakat")
	if not headless:
		_pruef(kz.target(o) == ["plakat"], "das Plakat geht auf %s" % [kz.target(o)])
		kz.use(["plakat"])
		await _warte(0.8)
		_pruef(main.overlay_kind == "fk_" + str(kz.name), "Fenster vom Konzert")
		await _foto("plakat")
	kz.req_start.rpc_id(1, fk.bandheld.FEST, -1)
	kz.req_start.rpc_id(1, 0, 0)   # zweimal gedrückt
	await _bis("Konzert fängt an", func(): return kz.phase == "einlass")


func _g_einlass() -> void:
	await _bis_sicht("die Leute kommen", func(): return fk.konzert.leute.size() > 10 and fk.konzert.leute.any(func(f): return f.n.visible))
	_sicht(func(): return fk.konzertschau.schmuck.size() == 2, "Schmuck am Bogen")


func _g_vorgruppe() -> void:
	await _bis("Vorgruppe", func(): return fk.konzert.phase == "vorband" and fk.konzertschau.vor_z == dat[0])
	await _bis_sicht("der Musiker aus dem Wald", func(): return not fk.konzertschau.gast.is_empty())
	await _bis_sicht("er spielt", func(): return fk.konzertschau.gast.ton.playing)
	await _am_feuer(Vector3(-7, 0, 1))
	await _foto("vorgruppe")


func _g_haupt() -> void:
	await _bis("hört das ausgesuchte Lied", func(): return main.juke.playing and main.juke.title == dat[0], 20.0)
	await _bis("Gastgeber hat die Tuba", func(): return fk.bandheld.wer.get(1, [0])[0] == 15)
	await _warte(3.0)
	await _foto("konzert")


## Ben ist gerade erst dazugekommen
func _g_spaet() -> void:
	var kz: Node = fk.konzert
	_pruef(kz.phase == "haupt" and fk.konzertschau.vor_z == dat[0], "Konzert läuft schon: %s, Vorgruppe %d" % [kz.phase, fk.konzertschau.vor_z])
	_pruef(int(main.minen2.grotten.raum[0].fest) > Time.get_ticks_msec(), "Grotten-Fest läuft noch")
	_pruef(fk.buehne.stufe() == 6 and fk.waldlieder.gebracht() == [23] and [3, 4, 5].all(func(k): return fk.bandsuche.dabei(k)), "Bühne, Lied und Bandmitglieder")
	_pruef(fk.bandheld.wer.get(1, [0])[0] == 15, "Gastgeber hat die Tuba")
	_pruef(fk.wunschabend.da_liste().size() == 1, "das Geschenk vom Wunsch-Abend")
	_pruef(fk.wanderstempel.zahl() == 5 and fk.spassrekorde.rekord("karussell") == dat[2], "Stempel und Rekorde")
	await _am_feuer(Vector3(-7, 0, 1))
	await _bis("hört das Lied mit", func(): return main.juke.playing and main.juke.title == dat[1], 20.0)
	await _bis_sicht("volle Bühne", func(): return fk.buehne.da_n == 6 and fk.waldlieder.blaetter.has(23) and [3, 4, 5].all(func(k): return fk.bandsuche.oben.size() > k and not fk.bandsuche.oben[k].is_empty()))
	_trommeln()
	_sicht(func(): return kz.leute.size() > 10 and fk.konzertschau.schmuck.size() == 2 and not fk.konzertschau.gast.is_empty(), "Leute, Schmuck und der Musiker aus dem Wald")
	await _bis_sicht("Stäbe am Rücken", func(): return main.players_node.get_children().all(func(p): return p.model == null or p.model.get_node_or_null("Wanderstab") != null))
	await _foto("konzert")
	var gr: Vector3 = main.minen2.grotte(0)
	await _hin(gr + Vector3(0, 0.3, 7.0), gr + Vector3(0, 1.7, -9.0))
	await _bis_sicht("das Bild an der Wand der Grotte", func(): return main.minen2.grotten.raum[0].n.visible and main.minen2.grotten.raum[0].hell > 1.5, 6.0)
	await _foto("grotte")


## Was die anderen schon geschafft haben, liegt auch für Ben da
func _g_zaehler() -> void:
	var n: Node = ecken.dinge[dat[0]]
	await _hin(n.welt(Vector3(0, 0.4, -5)), n.welt(Vector3(0, 1.4, 0)))
	await _bis("%s: Stand %d" % [n.art, dat[1]], func(): return (n.loch if n.art == "maulwurf" else n.hn) == dat[1], 6.0)
	if n.art != "maulwurf":
		await _bis_sicht("%s mit Stand %d" % [n.art, dat[1]], func(): return n.node != null and n.n == dat[1], 20.0)
		await _foto("spaet_" + n.art)


func _g_zugabe() -> void:
	await _bis("Zugabe", func(): return fk.konzert.phase == "zugabe")
	_pruef(fk.konzert.schon(4) and int(fk.konzert.daten().s["4"][0]) == fk.konzert.schluss, "Sterne vom Konzert")


func _g_danach() -> void:
	await _bis("Konzert ist auch hier vorbei", func(): return fk.konzert.phase == "")
	_sicht(func(): return fk.konzertschau.schmuck.is_empty() and fk.konzertschau.gast.is_empty(), "Schmuck und Musiker sind wieder weg")


func _g_wagen() -> void:
	var bt: Node = fk.bandtour
	var o: Vector3 = bt.heim().origin
	await _hin(o + Vector3(3.2, 0.3, 0), o + Vector3(0, 1.2, 0))
	if not headless:
		_pruef(bt.target(o) == ["wagen"], "der Bandwagen geht auf %s" % [bt.target(o)])
	bt.req_los.rpc_id(1, 5)
	await _bis("es geht los", func(): return bt.phase == "laden")


func _g_auf() -> void:
	var bt: Node = fk.bandtour
	_pruef(fk.trudeband.dabei() and bt.plaetze_n() == 4, "vier Plätze, zwei davon auf Trude")
	if not headless:
		_pruef(bt.target(main.local_player.global_position) == ["auf"], "kann aufsteigen")
	bt.req_mit.rpc_id(1, true)
	await _bis("sitzt hinten", func(): return main._my_id() in bt.mit)
	await _bis_sicht("Trude mit dem Gepäck", func(): return fk.trudeband.k != null and fk.trudeband.sachen.size() == 4)
	await _foto("wagen")


## Lena ist gerade erst dazugekommen
func _g_auf_trude() -> void:
	var bt: Node = fk.bandtour
	_pruef(bt.phase == "hin" and bt.zone == 5 and fk.trudeband.dabei(), "die Band ist unterwegs, Trude auch")
	await _bis("die Band fährt hier denselben Weg", func(): return bt.strecke.size() == dat[0].size() and bt.strecke[0].distance_to(dat[0][0]) < 0.1 and bt.buehnen_ort(5).origin.distance_to(dat[1]) < 0.1, 5.0)
	await _bis_sicht("Trude auf dem Weg", func(): return fk.trudeband.k != null)
	var o: Vector3 = fk.trudeband.punkt(fk.trudeband.meter())
	await _hin(o + Vector3(2.0, 0.3, 1.0), o + Vector3(0, 1.4, 0))
	for i in 8:   # der Wagen fährt weiter, also wieder hin und noch einmal
		if main._my_id() in bt.mit:
			break
		await _hin(fk.trudeband.punkt(fk.trudeband.meter()) + Vector3(2.0, 0.3, 1.0), fk.trudeband.punkt(fk.trudeband.meter()) + Vector3(0, 1.4, 0))
		bt.req_mit.rpc_id(1, true)
		await _warte(0.8)
	await _bis("sitzt auf Trude", func(): return bt.mit.find(main._my_id()) == 2)
	await _warte(1.0)
	if not headless:
		_pruef(main.local_player.global_position.distance_to(fk.trudeband.sitz(0)) < 1.0, "oben auf dem Panzer, %.1f m daneben" % main.local_player.global_position.distance_to(fk.trudeband.sitz(0)))
	_pruef(not main.draussen.spaet.ort(11).is_empty() and main.draussen.spaet.dinge[11].auf_tour() if main.draussen.spaet.get("dinge") is Dictionary else true, "in Zone 11 ist Trudes Platz leer")
	await _foto("trude")


func _g_auf_trude_sehen() -> void:
	if not headless:
		var p: Node3D = main._player(dat[0])
		await _bis("sieht: Lena sitzt auf Trude", func(): return p.global_position.distance_to(fk.trudeband.sitz(0)) < 2.5, 5.0)


func _g_spielt() -> void:
	var bt: Node = fk.bandtour
	await _bis("die Band spielt am Rastlager", func(): return bt.phase == "spielt" and bt.mit.is_empty())
	var bo: Transform3D = bt.buehnen_ort(5)
	await _hin(bo * Vector3(-5.5, 0.4, 1.0), bo * Vector3(5, 1.2, 0))
	await _bis("hört die Band", func(): return main.juke.playing, 20.0)
	await _bis_sicht("Trude hat abgeladen", func(): return fk.trudeband.k != null and not fk.trudeband.sachen[0].visible)
	await _foto("tour")


func _g_daheim() -> void:
	await _bis("die Band ist wieder da", func(): return fk.bandtour.phase == "" and not fk.trudeband.dabei())
	await _bis_sicht("Trude ist nach Hause gegangen", func(): return fk.trudeband.k == null)


func _sim() -> void:
	var b: Node = fk.bandheld
	var BN = b.BN
	var SATZ = b.SATZ
	seed(7)
	var instr := [0, 1, 2, 3, 4, 10, 11, 12, 13, 14, 15, 101, 104, 109, 111, 117, 122]
	var lieder := []
	for i in 14:
		lieder.append([b.lieder()[i], SATZ.satz(SATZ.auspacken(SATZ.packen(BN.laenger(b._noten(i)))))])
	for st in [0, 1, 2]:
		var paare := 0
		var weg := 0
		var bei := {}
		var mehr := {}
		for x in lieder:
			var vier := {}
			var funf := {}
			for w in instr:
				var bahn: Array = BN.bahn(x[1], w, st)
				var a = _spiel(BN, bahn, 0.87)
				var c = _spiel(BN, bahn, 0.96)
				vier[w] = a
				funf[w] = c
				bei.get_or_add(w, []).append(int(c[0]))
			for v in instr:
				for f in instr:
					if v != f and vier[v][1] == 4 and funf[f][1] == 5:
						paare += 1
						if vier[v][0] >= funf[f][0]:
							weg += 1
							mehr[f] = int(mehr.get(f, 0)) + 1
		print("PROBE Stufe %d: 4 Sterne auf Instrument A, danach 5 Sterne auf B: %d von %d Paaren gehen verloren, je B: %s" % [st, weg, paare, mehr])
		for w in bei:
			print("PROBE   Instrument %d fehlerarm im Mittel %d Punkte" % [w, bei[w].reduce(func(x, y): return x + y) / bei[w].size()])
	for st in [0, 1]:
		for q in [0.7, 0.8, 0.9]:
			for mit in [2, 3, 4, 5]:
				var ok := 0
				var okm := 0
				var summe := 0
				for n in 280:
					var lied: Dictionary = lieder[n % 14][1]
					var o: Array = BN.stellen(lied.schlag)
					var alle := 0
					var fast := 0
					var bahnen := []
					for k in mit:
						bahnen.append(BN.bahn(lied, [0, 1, 2, 3, 4][k], st) if n < 14 else _cache["%d_%d_%d" % [n % 14, k, st]])
						if n < 14:
							_cache["%d_%d_%d" % [n, k, st]] = bahnen[-1]
					for e in o:
						var gut := 0
						var leer := 0
						for k in mit:
							var da := 0
							var tr := 0
							for nn in bahnen[k]:
								if nn[0] >= e[0] and nn[0] < e[1]:
									da += 1
									tr += int(randf() < q)
							if da == 0:
								leer += 1
							elif tr >= ceili(da * 0.6):
								gut += 1
						if gut + leer == mit and gut >= 2:
							alle += 1
						if gut + leer >= mit - 1 and gut >= 2:
							fast += 1
					summe += alle
					ok += int(alle >= 4)
					okm += int(fast >= 4)
				print("PROBE Zauber Stufe %d, jeder trifft %d%%, zu %d: im Mittel %.1f Stellen, Harz bei allen in %d%% der Lieder, wenn einer patzen darf %d%%" % [st, int(q * 100), mit, summe / 280.0, ok * 100 / 280, okm * 100 / 280])
	print("PROBE Stellen je Lied: %s" % [lieder.map(func(x): return BN.stellen(x[1].schlag).size())])


var _cache := {}


func _spiel(BN, bahn: Array, q: float) -> Array:
	var l = BN.Lauf.new(bahn.duplicate(true))
	var i := 0
	var t := 0.0
	while not bahn.is_empty() and t < bahn[-1][0] + bahn[-1][2] + 500.0:
		while i < bahn.size() and bahn[i][0] <= t:
			for s in l.haelt.keys():
				l.los(s)
			if randf() < q:
				var v := 0.0 if randf() < 0.6 else 80.0
				l.druck(bahn[i][1], bahn[i][0] + v)
				if bahn[i][4] >= 0:
					l.druck(bahn[i][4], bahn[i][0] + v)
			i += 1
		if l.harz_voll(t):
			l.zuenden(t)
		l.lauf(t)
		t += 16.0
	return [l.punkte, l.sterne()]


func _probe(g: int) -> void:
	var b: Node = fk.bandheld
	main.prog["klangholz"] = [4, 11]
	main.prog["bandheld"] = {}
	main.sync_prog.rpc(main.prog)
	await _warte(1.0)
	main.local_player.global_position = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
	await _soll(g, "instrument", [104], 60.0)
	_pruef(b.platz_geben(1, 0, 0, -1, false), "Host spielt mit")
	await _soll(g, "spielen")
	var t: String = fk.bandbuch.titel(1)[0]
	b.ergebnis(g, t, 0, 85, 100, 20, 9000, true)
	b.ergebnis(g, t, 104, 100, 100, 100, 7000, true)
	print("PROBE erst 85 von 100 mit 9000 Punkten, dann 100 von 100 mit 7000: in der Tafel steht ", b.bestenliste(t), ", im Band-Buch ", fk.bandbuch.sterne("Mia", t), " Sterne")
	for x in fk.bandbuch.titel(0):
		b.ergebnis(g, x, 104, 100, 100, 100, 5000, true)
	await _bis("Mia hat Schmuck beim Host", func(): return fk.bandbuch.stuecke("Mia") == [0], 5.0)
	await _soll(g, "schmuck", [0])
	await _bis_sicht("Schmuck an Mias Instrument beim Host", func(): return main._player(g).model.get_node_or_null("BandInstrument/Schmuckband") != null, 5.0)
	fk.bandheld.zauber.stelle.rpc(3)
	var r: int = await _dazu(2)
	if r != 0:
		await _soll(r, "schmuck fremd", [g])
		await _soll(r, "instrument", [111], 60.0)
		await _soll(r, "bahn sehen")
		await _soll(g, "bild", ["drei"])
		_pruef(b.wer.size() == 3, "drei spielen")
		# Ben spielt nicht: kein Zauber mehr moeglich
		var o: Array = b.BN.stellen(main.juke.lied.schlag)
		b.zauber.neu()
		for k in o.size():
			for s in [1, g]:
				b.zauber.melden(s, k, 1, o[k][1])
		print("PROBE Mia und der Host treffen alle %d goldenen Stellen, Ben keine: %d Mal Zauber" % [o.size(), b.zauber.n])
		await _soll(r, "leg hin")
	await _soll(g, "leg hin")
	b.weg(1)
	main.stop_song.rpc()
	main.prog["waldlied"] = {"g": [23], "b": 0}
	main.prog["buehne"] = {"st": 1, "t": 0.0}
	main.sync_prog.rpc(main.prog)
	main.local_player.global_position = main._flat(main.FIRE_POS) + Vector3(-4, 0.3, 2)
	fk.waldlieder.warte = 0.0
	await _bis("Noten-Kiste geht auf", func(): return fk.waldlieder.kiste_n() == 1 and fk.waldlieder.gebracht().size() == 5, 30.0)
	await _soll(g, "kiste", [fk.waldlieder.gebracht()])
	if r != 0:
		await _soll(r, "kiste", [fk.waldlieder.gebracht()])


func _g_schmuck() -> void:
	await _bis("hat den Schmuck im Buch", func(): return fk.bandbuch.stuecke("Mia") == [int(dat[0])])
	await _bis_sicht("Schmuck am eigenen Instrument", func(): return main.local_player.model.get_node_or_null("BandInstrument/Schmuckband") != null)
	print("PROBE Mia Karte: ", fk.bandheld.anzeige.karte if fk.bandheld.anzeige else null)
	await _foto("schmuck")


func _g_schmuck_fremd() -> void:
	await _bis("Ben kennt Mias Schmuck", func(): return fk.bandbuch.stuecke("Mia") == [0])
	await _bis("Ben sieht zwei an der Bahn", func(): return fk.bandheld.wer.size() == 2)
	print("PROBE Ben: Zauber-Stellen ", fk.bandheld.zauber.n, " wer ", fk.bandheld.wer, " bandwahl.da ", fk.bandwahl.da())
	await _bis_sicht("Mias Schmuck", func(): return main._player(dat[0]) and main._player(dat[0]).model.get_node_or_null("BandInstrument/Schmuckband") != null)


func _g_bahn_sehen() -> void:
	await _bis_sicht("die eigene Bahn", func(): return fk.bandheld.spiele, 20.0)
	await _warte(3.0)
	await _foto("ben_drei")


func _g_bild() -> void:
	await _foto(dat[0])


func _g_kiste() -> void:
	await _bis("dieselben Lieder", func(): return fk.waldlieder.gebracht() == dat[0].map(func(z): return int(z)), 8.0)
	await _bis("hoert das erste neue Lied", func(): return main.juke.playing and main.juke.title == fk.waldlieder.titel(int(dat[0][1])), 15.0)
	await _bis_sicht("Blaetter haengen", func(): return dat[0].all(func(z): return fk.waldlieder.blaetter.has(int(z))), 8.0)
	await _foto("kiste")
