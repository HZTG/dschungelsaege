extends Node
## Update 158: alles rund ums Dazukommen und Weggehen.
## - Verbindung weg: das Spiel geht von selbst wieder hinein (PAUSEN), der Host hebt Stämme und Wirkungen so lange auf.
## - Andere Version: das Spiel holt sie von der normalen Update-Adresse (main._do_update) und tritt danach selbst wieder bei.
##   Vom Mitspieler kommt dabei nur eine Zahl, nie ein Programm.
## - Der Host schickt seinen Gästen in kleinen Stücken eine Kopie der Welt (weltkopie.gd), damit jeder weitermachen kann.
## - Wer neu in einer Welt ist, bekommt ein Päckchen von Opa, und Lumi zeigt nur das Nötigste.

const KOPIE := preload("res://weltkopie.gd")
const WAHL := preload("res://weltwahl.gd")
const WIRT := preload("res://wirt.gd")
const PAUSEN := [2.0, 4.0, 8.0, 12.0, 20.0, 30.0, 45.0, 60.0, 60.0]
const STILL_WEG := 8.0             # so lange kommt nichts mehr von einem Mitspieler, dann ist er weg. Kurze Haker am Handy dauern bis 2 Sekunden
const LADE_WEG := 45.0             # solange er zum ersten Mal lädt oder sein Handy das Spiel anhält (ich_lade)
const LADE_KURZ := 12.0            # kürzer wird es auch auf einem schnellen Rechner nicht
const LADEZEIT := "user://ladezeit.txt"  # der längste Stillstand beim letzten Laden in Sekunden
const GEDULD_MS := 60000           # ENet wirft sonst schon raus, wenn dasselbe Paket ein paarmal verloren geht. Ob jemand wirklich weg ist, merkt _stille
const STABIL := 20.0               # so lange muss die Verbindung halten, dann zählen die Versuche von vorn
const MARKE := "user://wieder_rein.json"
const MARKE_GILT := 1800.0
const KENNUNG := "DSN1"
const PLATZ_MS := 6000
const AUFHEBEN_MS := 600000
const STUECK := 4096
const STUECK_PAUSE := 0.1
const GROSS := 131072              # größere Welten gehen nur bei jedem zweiten Speichern hinaus
const TAKT := 17.0                 # mit Gästen wird so oft gespeichert, dann ist ihre Kopie höchstens etwa 20 s alt
const TAKT_MS := 16.0              # dauert ein Speichern länger als ein Bild, bleibt es beim langsamen Takt
const SPIEL := 12.0                 # so weit darf ein Gast bei schlechter Leitung daneben sein
const SPUR_N := 32                 # Orte je Gast: alle 0,25 s einer, dazu die sicheren (ich_bin_hier)
const HIER_S := 0.4                # so oft schickt ein Gast unterwegs seinen Ort sicher
const GEDULD := 12                 # so oft wird nachgesehen (alle 0,25 s), bevor es Nein heißt
const WARTENDE_MAX := 8
const GEMEINSAM_M := 14.0
const GESCHENK := ["melone", 3]

var main: Node
var log_an := "--netzlog" in OS.get_cmdline_user_args()
# Gast
var code := ""                     # wohin wir verbunden sind
var host_v := 0
var tschuess_von := ""
var gast_seit := 0.0
var wieder := {}                   # läuft gerade ein Wieder-Hinein: {code, n, name, pos, yaw}
var warten := false
var warte_t := 0.0
var gezeigt := -1
var lade_uhr := 0                  # letztes Bild beim Laden (ms), 0 = lädt nicht
var lade_still := 0.0              # längster Stillstand bisher
var selbst := false                # die Meldung kommt von hier, nicht von einladen.gd
var empfang := {}
var angekommen := {}               # fertig empfangen, wartet aufs Prüfen
var kopie_da := false
var antwort := ""
# Host
var leute := {}                    # peer -> {v, ab (Abdruck seiner Kennung), name, wunsch (so hat er sich vorgestellt)}
var geraete := {}                  # Host: wem welcher Name gehört (wirt.gd). Steht im Spielstand, geht nie an die Gäste (main.spielstand)
var weg := {}                      # Rechner + Name (zwei können gleich heißen) -> {pos, bis}
var paket := PackedByteArray()
var paket_sha := PackedByteArray()
var sende := {}                    # {roh, an, nr}
var stueck_t := 0.0
var kopie_ms := -999999
var kopie_n := 0
var speicher_n := 0                # wie oft schon gespeichert (Ruckel-Messung)
var speicher_ms := 0.0             # so lange dauerte das letzte Speichern
var auftrag := -1                  # Neben-Thread: packen (Host) oder prüfen (Gast)
var eilig := false
var geht_gerade := false
var bestaetigt := {}
var weg_t := 0.0
var spur := {}                     # Host: Gast -> seine letzten Orte
var spur_t := 0.0
var hier_t := 0.0                  # Gast
var hier_ort := Vector3.INF
var wartende := {}                 # Host: Gast -> so viele Bitten warten gerade
var platz := Vector3.ZERO         # hierhin kam ich gerade zurück (_hinstellen)
var platz_bis := 0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_verbunden)   # vor main: die Kennung muss vor req_hello da sein
	multiplayer.peer_connected.connect(func(id): if multiplayer.is_server(): _kennung(id))
	multiplayer.peer_connected.connect(_nicht_drosseln)
	multiplayer.peer_packet.connect(_post)
	_menue_da.call_deferred()


## Schwankt eine Leitung, wirft ENet von sich aus die meisten Orte der Figuren weg. Für unsere paar Bytes ist das falsch:
## Freunde blieben sekundenlang stehen, und _stille hielt sie für getrennt. Deshalb nie langsamer werden, und bei Verlust länger Geduld haben.
func _nicht_drosseln(id: int) -> void:
	var mp := multiplayer.multiplayer_peer
	if mp is ENetMultiplayerPeer and (multiplayer.is_server() or id == 1):
		mp.get_peer(id).throttle_configure(5000, 32, 0)
		mp.get_peer(id).set_timeout(1024, GEDULD_MS, GEDULD_MS)


func _exit_tree() -> void:
	if auftrag >= 0:
		WorkerThreadPool.wait_for_task_completion(auftrag)


func _sag(t: String) -> void:
	if log_an:
		print("NETZWELT %d %s" % [Time.get_ticks_msec(), t])


func _orte() -> Array:
	return range(3).map(func(i): return main._slot_path(i))


# ---------------------------------------------------------------- Kennung: Version und Rechner

## Rohe Bytes statt rpc: bei verschiedenen Versionen passen die rpc-Nummern nicht zusammen, das hier geht immer
func _kennung(id: int) -> void:
	(multiplayer as SceneMultiplayer).send_bytes((KENNUNG + JSON.stringify({"v": main.VERSION, "p": int(main.probe.hier), "g": "" if multiplayer.is_server() else WIRT.kennung()})).to_utf8_buffer(), id)


func _post(id: int, b: PackedByteArray) -> void:
	if b.size() > 200 or b.slice(0, 4).get_string_from_ascii() != KENNUNG:
		return
	var d = JSON.parse_string(b.slice(4).get_string_from_utf8())
	if not d is Dictionary or not KOPIE._zahl(d.get("v")):
		return
	var v := clampi(int(d.v), 0, 99999)
	if multiplayer.is_server():
		if leute.has(id):
			return   # nur einmal: sonst löst ein fremdes Programm beliebig viele Update-Anfragen aus
		leute[id] = {"v": v, "ab": WIRT.abdruck(str(d.get("g", ""))), "name": ""}
		if v > main.VERSION:
			main._check_update(false)   # dann steht "Jetzt updaten" schon im Esc-Menü
	elif id == 1 and host_v == 0:
		host_v = v
		if v != main.VERSION:
			Engine.set_meta("netz_version", {"v": v, "code": code, "p": int(d.get("p", 0)) == 1 if KOPIE._zahl(d.get("p", 0)) else false})
			main._show_menu.call_deferred("")


# ---------------------------------------------------------------- Gast: hinein, heraus, wieder hinein

func _verbunden() -> void:
	code = main.einladen.ziel if main.einladen.ziel != "" else str(wieder.get("code", ""))
	host_v = 0
	gast_seit = 0.0
	_kennung(1)
	_drin.call_deferred()


func _drin() -> void:
	if not main.in_game:
		return
	if wieder.get("pos") is Vector3 and main.local_player:
		_hinstellen(wieder.pos)
		main.local_player.yaw = float(wieder.get("yaw", 0.0))
	main.tutor.beim_freund_kurz()
	_sag("DRIN versuch=%d" % int(wieder.get("n", 0)))


## Trennt sofort, auch wenn die andere Seite nicht mehr antwortet. Nie peer_disconnect_now(): Godot 4.4 löscht so einen Peer im nächsten
## poll() mitten im Durchgehen seiner Liste, und im fertigen Spiel (Release) stürzt der Gastgeber dabei ab. Im Editor merkt man nichts.
static func leitung_kappen(netz: ENetMultiplayerPeer, id: int) -> void:
	netz.get_peer(id).set_timeout(0, 1000, 2000)   # keine Antwort: nach 2 s ist auch der Platz frei
	netz.disconnect_peer(id, true)
	netz.peer_disconnected.emit(id)   # mit Gewalt meldet Godot das nicht selbst


## multiplayer.server_disconnected
func getrennt() -> void:
	if tschuess_von != "" or Engine.has_meta("netz_version"):
		return   # schon auf dem Weg ins Menü
	if code == "" or host_v == 0:
		main._show_menu("Dein Freund hat das Spiel beendet." if gast_seit > STABIL else "Du bist gleich wieder rausgeflogen. Wahrscheinlich habt ihr verschiedene Versionen. Startet beide das Spiel neu, dann passt es.")
		return
	var w := {"code": code, "n": int(wieder.get("n", 0)), "name": _host_name()}
	if main.local_player:
		w.merge({"pos": main.local_player.position, "yaw": main.local_player.yaw})
	Engine.set_meta("netz_wieder", w)
	_sag("GETRENNT")
	main._show_menu("")


## Verbinden ging nicht. true = der nächste Versuch läuft schon, das Menü bleibt stehen
func fehlgeschlagen() -> bool:
	if wieder.is_empty():
		return false
	main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_daneben()
	return true


func _host_name() -> String:
	var p = main._player(1)
	if p and p.player_name != "Holzfaeller":
		return p.player_name
	return _name_zu(code)


func _name_zu(c: String) -> String:
	for f in main.einladen.gemerkt:
		if f.code == c:
			return f.name
	return ""


static func _zu(name: String) -> String:
	return name if name != "" else "deinem Freund"


func _stand(text: String, laeuft: bool) -> void:
	selbst = true
	main.einladen.stand.emit(text, laeuft)
	selbst = false


## Hauptmenü steht: Gibt es noch etwas zu tun?
func _menue_da() -> void:
	if main.in_game or main.startmenu == null:
		return
	main.einladen.stand.connect(_einladen_sagt)
	var marke := _marke_lesen()
	if Engine.has_meta("netz_version"):
		var d: Dictionary = Engine.get_meta("netz_version")
		Engine.remove_meta("netz_version")
		Engine.remove_meta("netz_wieder")
		main.startmenu.zeig("freunde")
		version_anders(int(d.v), str(d.code), _name_zu(str(d.code)), bool(d.get("p", false)))
	elif Engine.has_meta("netz_wieder"):
		var w: Dictionary = Engine.get_meta("netz_wieder")
		Engine.remove_meta("netz_wieder")
		_los(w)
	elif not marke.is_empty():
		main.startmenu.zeig("freunde")
		if main.VERSION < int(marke.v):
			_stand("Das Update auf Version %d hat nicht geklappt. Mach das Spiel zu und starte es noch einmal." % int(marke.v), false)
		else:
			_los({"code": marke.code, "n": 0, "name": _name_zu(marke.code), "neu": true})
	elif Engine.has_meta("netz_ende"):
		Engine.remove_meta("netz_ende")
		main.startmenu.zeig("welten")
		WAHL.nach_unten(main)
	if wieder.is_empty():
		WAHL.offene_frage(main)


func _los(w: Dictionary) -> void:
	wieder = w
	main.menu_status.text = ""
	main.startmenu.zeig("freunde")
	if int(wieder.n) >= PAUSEN.size():
		_aufgeben()
		return
	warten = true
	warte_t = PAUSEN[int(wieder.n)]
	gezeigt = -1


func _daneben() -> void:
	wieder.n = int(wieder.n) + 1
	_sag("VERSUCH %d ging nicht" % int(wieder.n))
	_los(wieder)


func _aufgeben() -> void:
	var name: String = wieder.name
	var hat: bool = name != "" and KOPIE.liste([]).any(func(e): return e.w.von == name)
	wieder = {}
	_sag("AUFGEGEBEN")
	_stand(("Ich komme nicht mehr zu %s. Du hast aber eine Kopie der Welt: Du findest sie unter Welten." if hat else "Ich komme nicht mehr zu %s. Frag nach, ob die Welt noch offen ist.") % _zu(name), false)


## Meldungen von einladen.gd, solange wir wieder hinein wollen: leer = Abbrechen gedrückt, sonst ging etwas nicht
func _einladen_sagt(text: String, laeuft: bool) -> void:
	if selbst or laeuft:
		return
	if text == "":
		_marke_weg()
		wieder = {}
	elif not wieder.is_empty():
		_daneben()


func _gast_takt(delta: float) -> void:
	if main.in_game:
		gast_seit += delta
		if gast_seit > STABIL and not wieder.is_empty():
			wieder = {}
		return
	if wieder.is_empty() or not warten:
		return
	if main.oeffnet:   # er macht inzwischen seine eigene Welt auf
		wieder = {}
		return
	warte_t -= delta
	var s := ceili(warte_t)
	if s != gezeigt and s > 0:
		gezeigt = s
		if wieder.get("neu", false):
			_stand("Das Update ist drin. Ich gehe jetzt zu %s ..." % _zu(wieder.name), true)
		elif s == 1:
			_stand("Die Verbindung zu %s ist weg. Ich versuche es jetzt (%d von %d) ..." % [_zu(wieder.name), int(wieder.n) + 1, PAUSEN.size()], true)
		else:
			_stand("Die Verbindung zu %s ist weg. Ich versuche es in %d Sekunden (%d von %d)." % [_zu(wieder.name), s, int(wieder.n) + 1, PAUSEN.size()], true)
	if warte_t <= 0.0:
		warten = false
		wieder.erase("neu")
		_sag("VERSUCH %d" % (int(wieder.n) + 1))
		main.einladen.beitreten(wieder.code)


# ---------------------------------------------------------------- Verschiedene Versionen

## v kommt vom Mitspieler, geladen wird aber nur über main._check_update/_do_update (feste Adresse, dieselbe Prüfung wie immer)
func version_anders(v: int, ziel: String, name: String, probe := false) -> void:
	wieder = {}
	var wer := name if name != "" else "Dein Freund"
	if (v < main.VERSION and probe) or (v > main.VERSION and main.probe.hier):  # Update 167: die Probe lädt keine Updates
		_stand((("Du spielst die Probe mit Version %d. %s hat schon Version %d. Beende das Spiel, dann lädt Steam die neue Probe." if main.PLATTFORM.steam()
				else "Du spielst die Probe mit Version %d. %s hat schon Version %d. Lade dir die neue Probe, dann passt es.") % [main.VERSION, wer, v]) if v > main.VERSION else ("%s spielt die Probe mit Version %d, du hast schon %d. %s braucht die neue Probe." % [wer, v, main.VERSION, wer]), false)
		return
	if v < main.VERSION:
		_stand("%s hat noch Version %d, du hast schon %d. %s muss im Spiel Esc drücken und dann auf Jetzt updaten." % [wer, v, main.VERSION, wer], false)
		return
	if main.PLATTFORM.steam():
		_stand("%s hat schon Version %d. Beende das Spiel, dann lädt Steam das Update." % [wer, v], false)
		return
	_stand("%s hat schon Version %d. Ich hole sie für dich." % [wer, v], true)
	_marke_schreiben(ziel, v)
	await main._check_update(false)
	if not FileAccess.file_exists(MARKE):
		return   # abgebrochen
	if main.update_neu < v:
		_marke_weg()
		_stand("Version %d finde ich gerade nicht. Prüf dein Internet und versuch es in ein paar Minuten noch einmal." % v, false)
		return
	_stand("Ich lade Version %d. Danach gehe ich von selbst zu %s." % [main.update_neu, _zu(name)], true)
	await main._do_update()
	if not main.update_laeuft:
		_marke_weg()
		_stand("Das Update kam nicht an. Prüf dein Internet und versuch es noch einmal.", false)


func _marke_schreiben(c: String, v: int) -> void:
	main._store_text(MARKE, JSON.stringify({"code": c, "v": v, "zeit": Time.get_unix_time_from_system()}))


func _marke_weg() -> void:
	if FileAccess.file_exists(MARKE):
		DirAccess.remove_absolute(MARKE)


func _marke_lesen() -> Dictionary:
	if not FileAccess.file_exists(MARKE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(MARKE))
	_marke_weg()
	if not d is Dictionary or not d.get("code") is String or not KOPIE._zahl(d.get("v")) or not KOPIE._zahl(d.get("zeit")):
		return {}
	return d if absf(Time.get_unix_time_from_system() - float(d.zeit)) < MARKE_GILT else {}


## Runde 203: Wer spielt, schickt 20-mal pro Sekunde seinen Ort. Kommt STILL_WEG lang gar nichts, ist er weg, und wir trennen selbst:
## ENet fragt immer seltener nach und merkte es erst nach 20 bis 30 Sekunden. Der Host achtet auf alle, ein Gast nur auf den Host.
## Danach geht alles den gewohnten Weg (gast_weg, getrennt), auch von selbst wieder hinein.
func _stille(mp: MultiplayerPeer) -> void:
	if not mp is ENetMultiplayerPeer:
		return
	var ich_lade_ := is_instance_valid(main.menues.lade_ebene) if main.menues else false
	for p in main.players_node.get_children():
		if p.is_local() or not multiplayer.is_server() and p.peer_id != 1 or not p.peer_id in multiplayer.get_peers():
			continue
		if p.gesagt != ich_lade_:
			p.gesagt = ich_lade_
			# richtet das Handy erst noch die Grafik ein, sagt das letzte Mal nichts
			ich_lade.rpc_id(p.peer_id, lade_geduld(0.0 if main.HANDYFORMEN.erster_start(main) else ladezeit()) if ich_lade_ else 0.0)
		if p.stille <= (p.geduld if p.laedt else STILL_WEG):
			continue
		_sag("STILL %d seit %.1f s" % [p.peer_id, p.stille])
		if not multiplayer.is_server():
			mp.close()   # meldet server_disconnected, dann getrennt()
			return
		leitung_kappen(mp, p.peer_id)


## Jeder Rechner weiß vom letzten Mal, wie lange er beim Laden am Stück steht. Doppelt so lange plus etwas Luft warten die anderen
static func lade_geduld(steht: float) -> float:
	return LADE_WEG if steht <= 0.0 else clampf(steht * 2.0 + 4.0, LADE_KURZ, LADE_WEG)


static func ladezeit() -> float:
	return FileAccess.get_file_as_string(LADEZEIT).to_float() if FileAccess.file_exists(LADEZEIT) else 0.0


func _lade_messen() -> void:
	var jetzt_ := Time.get_ticks_msec()
	if main.menues and is_instance_valid(main.menues.lade_ebene):
		var still := (jetzt_ - lade_uhr) / 1000.0 if lade_uhr > 0 else 0.0
		if still > lade_still:
			lade_still = still
			if lade_geduld(still) > LADE_KURZ and still > ladezeit():   # gleich merken: flog er deswegen raus, warten sie beim nächsten Versuch länger
				_ladezeit_merken(still)
		lade_uhr = jetzt_
	elif lade_uhr > 0:
		if main.in_game:   # abgebrochen zählt nicht
			_ladezeit_merken(maxf(0.1, lade_still))
		lade_uhr = 0
		lade_still = 0.0


func _ladezeit_merken(sek: float) -> void:
	var f := FileAccess.open(LADEZEIT, FileAccess.WRITE)
	if f:
		f.store_string("%.2f" % sek)


## Solange jemand lädt (am Handy bis zu 30 Sekunden am Stück) oder sein Handy das Spiel anhält, antwortet er nicht und fliegt trotzdem nicht raus
@rpc("any_peer", "reliable")
func ich_lade(sek: float, handy := false) -> void:
	var ja := sek > 0.0
	var p = main._player(multiplayer.get_remote_sender_id())
	if p:
		if handy or (not ja and p.handy_weg):  # Runde 209: ein Gast sagt es nur dem Host, der sagt es allen. Der Host selbst sagt es jedem
			p.handy_weg = handy
			if handy and multiplayer.is_server():  # auf ihn wartet die Glanzstelle nicht mehr
				main.funktionen.bandheld.zauber.einer_weniger()
			var satz := ("%s hat das Handy kurz weggelegt." if handy else "%s ist wieder am Handy.") % p.player_name
			if multiplayer.is_server():
				main.notify.rpc(satz)
			else:
				main.notify_local(satz)
		p.laedt = ja
		p.geduld = clampf(sek, LADE_KURZ, LADE_WEG)
		p.stille = minf(p.stille, 0.0)
		_sag("LAEDT %d %s" % [p.peer_id, ja])


func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_PAUSED and main.in_game and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		for p in main.players_node.get_children():
			if p.peer_id in multiplayer.get_peers() and (multiplayer.is_server() or p.peer_id == 1):
				p.gesagt = true   # danach sagt _stille von selbst wieder Bescheid
				ich_lade.rpc_id(p.peer_id, LADE_WEG, true)
		multiplayer.multiplayer_peer.host.flush()


# ---------------------------------------------------------------- Host: wer kommt, wer geht

## Aus main.req_hello, vor _restore_inv. Gibt zurück, wie er in dieser Welt heißt
func gast_da(id: int, wunsch: String) -> String:
	var l: Dictionary = leute.get(id, {})
	for alt in leute.keys():   # er ist schon wieder da, bevor seine alte Verbindung als tot gilt
		if alt != id and l.get("ab", "") != "" and leute[alt].ab == l.ab and leute[alt].get("wunsch", "") == wunsch:
			main.kicked.rpc_id(alt, "Du spielst jetzt an einer anderen Stelle weiter.")
			main._on_peer_disconnected(alt)
			get_tree().create_timer(1.0).timeout.connect(func():
				if multiplayer.multiplayer_peer and alt in multiplayer.get_peers():
					# sofort, ohne auf Antwort zu warten: bis eine tote Leitung abläuft, meldete Godot sonst bei jedem Senden einen Fehler.
					# Nicht multiplayer.disconnect_peer: danach meldet Godot 4.4 keine Gäste mehr
					leitung_kappen(multiplayer.multiplayer_peer, alt))
	var wer := _ausweis(id, l.get("ab", ""), wunsch)
	var name: String = wer.name
	if l.is_empty():
		return name
	l.name = name
	l["wunsch"] = wunsch
	var w: Dictionary = weg.get(l.ab + name, {})
	if not w.is_empty():
		weg.erase(l.ab + name)
		an_platz.rpc_id(id, w.pos)
		main.notify.rpc("%s ist wieder da." % name)
		_sag("WIEDER DA %s" % name)
	elif not name in _gaeste():
		_neuer_freund(id, name)
	if wer.frage != "":
		main.frage.geraet(id, name, wer.frage)
	return name


## Host: der Name, unter dem seine Sachen liegen. Heißt schon jemand so, bekommt er eine Nummer dazu. Wer sich umbenannt hat, nimmt alles mit.
func _ausweis(id: int, ab: String, wunsch: String) -> Dictionary:
	var gemerkt: Dictionary = Engine.get_meta("saved_inv", {})
	var da := leute.keys().filter(func(p): return p != id).map(func(p): return leute[p].name) + [main.my_name]
	var wer: Dictionary = WIRT.ausweis(geraete, main.prog, main.stats, gemerkt, ab, wunsch, da)
	Engine.set_meta("saved_inv", gemerkt)
	if wer.umbenannt:
		umgezogen(str(wer.get("alt", "")), wer.name)
	taufen(id, wer.name, "" if wer.name == wunsch else "Hier gibt es schon %s. Damit euch niemand verwechselt, heißt du in dieser Welt %s." % [wunsch, wer.name])
	return wer


## Host: ein Spieler heißt jetzt anders. Möbel und geheime Aufträge stehen nicht in main.prog
func umgezogen(alt: String, neu: String) -> void:
	for i in main.pieces:
		if main.pieces[i].get("wer", "") == alt:
			main.pieces[i].wer = neu
	var geheim: Dictionary = main.funktionen.auftrag.geheim
	if geheim.has(alt):
		geheim[neu] = geheim[alt]
		geheim.erase(alt)
	main.waechter.dabei = main.waechter.dabei.map(func(n): return neu if n == alt else n)   # derselbe Lauf im Nebeltal zählt nicht noch einmal
	main.sync_prog.rpc(main.prog)
	main.sync_stats.rpc(main.stats)


## Host: so heißt er hier. Was die Figur später selbst als Namen schickt, zählt nicht mehr (player.sync_state)
func taufen(id: int, name: String, satz: String) -> void:
	var p: Node3D = main._player(id)
	if p:
		p.set_meta("getauft", true)
		p.roh_name = name
		p.player_name = main.SPRACHE.person(name)
	if id in multiplayer.get_peers():
		dein_name.rpc_id(id, name, satz)


@rpc("authority", "call_remote", "reliable")
func dein_name(name: String, satz: String) -> void:
	main.my_name = KOPIE.SPEICHER.spieler_name(name)
	if main.local_player:
		main.local_player.player_name = main.SPRACHE.person(main.my_name)
	if satz != "":
		main.notify_local(satz)


## Host, aus frage.gd: Er ist der von früher, nur mit einem neuen Gerät
func selber(id: int, neu: String, alt: String) -> void:
	if main._pname(id) != neu or not leute.has(id) or alt == main.my_name or leute.values().any(func(l): return l.name == alt):
		return
	var gemerkt: Dictionary = Engine.get_meta("saved_inv", {})
	gemerkt[neu] = main.inv.get(id, {})
	main.inv.erase(id)
	WIRT.zusammen(geraete, main.prog, main.stats, gemerkt, leute[id].ab, neu, alt)
	Engine.set_meta("saved_inv", gemerkt)
	umgezogen(neu, alt)
	leute[id].name = alt
	taufen(id, alt, "Willkommen zurück! Alles von früher gehört wieder dir.")
	_ablegen(id, alt)   # was er gerade trägt, kommt zu dem, was noch auf ihn wartet
	main._restore_inv(id, alt)


## Aus main._on_peer_disconnected. Holz, Karre und Wirkungen warten auf ihn (mitnahme_geben), egal wie er gegangen ist
func gast_weg(id: int, p: Node3D) -> void:
	var l: Dictionary = leute.get(id, {})
	var nm: String = l.name if l.get("name", "") != "" else p.player_name
	leute.erase(id)
	if not p.has_meta("drin"):   # er war nie richtig da
		return
	var d := _ablegen(id, nm)
	main.holz2.karre_liste.erase(id)   # sonst kippt holz2 sie zusätzlich auf den Boden
	if geht_gerade or l.is_empty() or l.name == "" or l.has("tschuess") or l.ab == "":
		return
	weg[l.ab + l.name] = {"pos": p.global_position, "bis": Time.get_ticks_msec() + AUFHEBEN_MS}
	main.notify.rpc("%s hat die Verbindung verloren. Die Stämme sind sicher aufgehoben." % l.name)
	_sag("WEG %s holz=%d" % [l.name, d.get("sack", []).size()])


## Host: was er trägt und schiebt, wartet unter diesem Namen (mitnahme_geben)
func _ablegen(id: int, nm: String) -> Dictionary:
	var d := _gepaeck(main.carry_list.get(id, []), main.holz2.karre_liste.get(id, []), main.buffs.get(id, {}), Time.get_ticks_msec() / 1000.0)
	if not d.is_empty():
		var alt: Dictionary = main.prog.get("mitnahme", {})
		for k in ["sack", "karre"]:   # liegt schon etwas da, kommt es dazu
			if alt.get(nm, {}).has(k):
				d[k] = alt[nm][k] + d.get(k, [])
		main.prog["mitnahme"] = alt.merged({nm: d}, true)
	return d


## Host, beim Speichern: was jeder gerade trägt und schiebt und welche Wirkungen noch laufen. {Name: {sack, karre, wirkung (Restsekunden)}}
## Wer länger weg ist, dessen Sachen bleiben liegen, bis er wiederkommt.
func mitnahme() -> Dictionary:
	var alle: Dictionary = main.prog.get("mitnahme", {}).duplicate()
	var jetzt := Time.get_ticks_msec() / 1000.0
	for p in main.players_node.get_children():
		var id: int = p.peer_id
		if id != 1 and not p.has_meta("hallo"):  # sein Name ist noch nicht da
			continue
		alle[main._pname(id)] = _gepaeck(main.carry_list.get(id, []), main.holz2.karre_liste.get(id, []), main.buffs.get(id, {}), jetzt)
	for n in alle.keys():
		if alle[n].is_empty():
			alle.erase(n)
	return alle


func _gepaeck(sack: Array, karre: Array, wirkung: Dictionary, jetzt: float) -> Dictionary:
	var d := {}
	if not sack.is_empty():
		d["sack"] = sack.duplicate(true)
	if not karre.is_empty():
		d["karre"] = karre.duplicate(true)
	var w := {}
	for b in wirkung:
		if float(wirkung[b]) - jetzt > 1.0:
			w[b] = float(wirkung[b]) - jetzt
	if not w.is_empty():
		d["wirkung"] = w
	return d


## Aus main._restore_inv: er ist wieder da und bekommt sein Holz zurück, genau einmal
func mitnahme_geben(id: int, name: String) -> void:
	var alle = main.prog.get("mitnahme")
	if not alle is Dictionary or not alle.get(name) is Dictionary:
		return
	var d: Dictionary = alle[name]
	alle.erase(name)
	var sack := _staemme(d.get("sack"))
	if not sack.is_empty():
		main._set_carry_list(id, sack)
	main.holz2.karre_liste[id] = _staemme(d.get("karre"))
	if main.holz2.karren.has(id):   # sie steht oft schon da, bevor er seinen Namen sagt, und bliebe sonst bei allen leer
		main.holz2._karre_senden(id)
	if d.get("wirkung") is Dictionary:
		main.buffs[id] = main.buffs.get(id, {})
		for b in d.wirkung:
			main.buffs[id][b] = Time.get_ticks_msec() / 1000.0 + float(d.wirkung[b])
		if d.wirkung.has("leucht"):   # das Licht hing an seiner alten Figur
			main.funktionen.taverne.leucht_fx.rpc(id, float(d.wirkung.leucht))
		main._send_inv(id)


## JSON kennt nur Kommazahlen: Zone und Güte wieder ganz
func _staemme(l) -> Array:
	var out := []
	if l is Array:
		for x in l:
			if x is Array and x.size() >= 2:
				out.append([int(x[0]), float(x[1])] + ([int(x[2])] if x.size() > 2 else []))
	return out


func _weg_takt() -> void:
	for n in weg.keys():
		if Time.get_ticks_msec() > int(weg[n].bis):
			weg.erase(n)


## Wer schon einmal hier war. Welten von früher: alle, die etwas in dieser Welt haben
func _gaeste() -> Array:
	if not main.prog.get("gaeste") is Array:
		main.prog["gaeste"] = WIRT._bekannt(main.prog, main.stats, Engine.get_meta("saved_inv", {})).keys()
	return main.prog.gaeste


const NEU_RUHE := 300.0    # so lange lassen die Affen einen neuen Freund in Ruhe: sonst war das Holz aus Lumis Schritten weg und sie fing von vorn an
var neulinge := {}         # Host: Nummer -> true, bis der erste gemeinsame Baum liegt


func _neuer_freund(id: int, name: String) -> void:
	main.prog.gaeste = (main.prog.gaeste + [name]).slice(-100)
	main._give(id, GESCHENK[0], GESCHENK[1])
	neulinge[id] = true
	main.klau_zeit[id] = float(main.prog.get("spielzeit", 0.0)) + NEU_RUHE
	_sag("NEU %s" % name)
	await get_tree().create_timer(1.5).timeout
	if not main.in_game or not leute.has(id):
		return
	for p in multiplayer.get_peers() + PackedInt32Array([1]):
		if p != id:
			main.notify.rpc_id(p, "%s ist neu hier. Sagt Hallo und fällt zusammen einen Baum!" % name)
	willkommen.rpc_id(id, main.my_name)


## Runde 217: Lumi führt den Neuen zum Gastgeber, zum ersten gemeinsamen Baum und zum Sägebock. Opas Geschenk packt er danach aus
@rpc("authority", "call_remote", "reliable")
func willkommen(name: String) -> void:
	name = KOPIE.SPEICHER.spieler_name(name)
	while main.anfang.aktiv() or main.film.an:   # erst der eigene Holzfäller und Opas Szene
		await get_tree().create_timer(0.5).timeout
	main.tutor.gast_los(name, 1)
	_sag("WILLKOMMEN bei %s" % name)
	while not main.tutor.fertig() or main.overlay_kind != "":
		await get_tree().create_timer(1.0).timeout
	main.freunde.unwrap_fx(main._my_id(), "3 Melonen", "Opa", -1, [["melone", 3]])
	main.notify_local("Opa: „Noch so ein Hungriger. Da, drei Melonen. Und jetzt hilf mit!“")


## Host, aus funktionen.on_fell: Steht bei diesem Baum ein Neuer mit einem Freund zusammen?
func gefaellt(idx: int) -> void:
	if neulinge.is_empty():
		return
	var ort: Vector3 = main.tree_pos(idx)
	var da: Array = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(ort) < GEMEINSAM_M)
	for p in da:
		if neulinge.has(p.peer_id) and da.size() > 1:
			neulinge.erase(p.peer_id)
			var freund = da.filter(func(q): return q != p)[0]
			gemeinsam_fx.rpc(ort, main._pname(p.peer_id), main._pname(freund.peer_id))


@rpc("authority", "call_local", "reliable")
func gemeinsam_fx(ort: Vector3, a: String, b: String) -> void:
	_sag("GEMEINSAM %s %s" % [a, b])
	if DisplayServer.get_name() == "headless" or main.local_player == null or main.local_player.global_position.distance_to(ort) > 40.0:
		return
	main.play_sfx("fanfare", ort, -4.0)
	main.chips(ort + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.3), 40)
	main.notify_local("%s und %s: euer erster gemeinsamer Baum! Der Baum fand es nicht so toll." % [a, b])


## Spiel abgestürzt und neu gestartet: dann weiß nur der Host noch, wo er stand
@rpc("authority", "call_remote", "reliable")
func an_platz(pos: Vector3) -> void:
	if not wieder.has("pos") and pos.is_finite() and main.local_player:
		_hinstellen(pos)


@rpc("any_peer", "call_remote", "reliable")
func req_tschuess() -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and leute.has(id):
		leute[id]["tschuess"] = true


@rpc("authority", "call_remote", "reliable")
func tschuess(name: String) -> void:
	tschuess_von = KOPIE.SPEICHER.spieler_name(name)
	_fertig_pruefen(true)
	Engine.set_meta("netz_ende", true)
	_sag("TSCHUESS von %s kopie=%s" % [tschuess_von, kopie_da])
	main._show_menu.call_deferred(("%s hat aufgehört. Unter Welten kannst du selbst weiterspielen." if kopie_da and main.probe.darf(main.unlocked_zone) else "%s hat aufgehört.") % tschuess_von, true)


## Vor dem Verlassen (Menü oder Beenden). true = die Welt ist schon gespeichert
func geht() -> bool:
	var mp := multiplayer.multiplayer_peer
	if not main.in_game or mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or not mp is ENetMultiplayerPeer:
		return false
	if not multiplayer.is_server():
		req_tschuess.rpc_id(1)
		mp.host.flush()
		return true
	if geht_gerade or _empfaenger().is_empty():
		return false
	geht_gerade = true
	main.notify_local("Deine Freunde bekommen noch schnell die Welt ...")
	main.autosave_acc = -1000.0   # sonst wäre der eigene Stand gleich wieder ein anderer
	bestaetigt.clear()
	eilig = true
	main.save_game()
	var bis := Time.get_ticks_msec() + 2500
	while not eilig and Time.get_ticks_msec() < bis and _empfaenger().any(func(p): return not bestaetigt.has(p)):
		await get_tree().process_frame
	_sag("GEHT bestaetigt=%d von %d" % [bestaetigt.size(), _empfaenger().size()])
	tschuess.rpc(main.my_name)
	mp.host.flush()
	await get_tree().create_timer(0.3).timeout
	return true


# ---------------------------------------------------------------- Kopie der Welt

## Aus main._host nach dem Laden
func welt_beginnt() -> void:
	var ich: String = KOPIE.SPEICHER.spieler_name(main.name_edit.text)
	if KOPIE.anfang(main.prog, ich):   # Welt von einem Freund: sein Haus bleibt seins (wirt.gd würde es umschreiben)
		main.prog["wirt"] = ich
	if not wieder.is_empty():   # eigene Welt aufgemacht, während wir noch zum Freund wollten
		wieder = {}
		main.einladen.suche += 1


func vor_speichern() -> void:
	if not KOPIE.kopf_ok(main.prog.get("welt")):
		welt_beginnt()
	KOPIE.weiter(main.prog)


func _empfaenger() -> Array:
	return Array(multiplayer.get_peers()).filter(func(p): return leute.has(p) and leute[p].v == main.VERSION and leute[p].name != "")


## Sekunden bis zum nächsten Speichern
func speicher_takt(gaeste: int) -> float:
	return TAKT if gaeste > 0 and speicher_ms <= TAKT_MS and kopie_n <= GROSS else main.AUTOSAVE_SECONDS


## Aus main.save_game mit dem gespeicherten Text
func gespeichert(text: String) -> void:
	if _empfaenger().is_empty():
		eilig = false
		return
	if eilig:
		eilig = false
		sende = {}
		if auftrag >= 0:
			WorkerThreadPool.wait_for_task_completion(auftrag)
			auftrag = -1
		_packen(text)
		_abschicken()
		while not sende.is_empty():
			_stueck_los()
	elif auftrag < 0 and sende.is_empty() and Time.get_ticks_msec() - kopie_ms > (55000 if kopie_n > GROSS else 0):
		auftrag = WorkerThreadPool.add_task(_packen.bind(text), false, "Welt packen")


func _packen(text: String) -> void:
	paket = KOPIE.packen(text)
	paket_sha = KOPIE._sha(paket)


func _abschicken() -> void:
	var roh := paket
	paket = PackedByteArray()
	if roh.is_empty() or roh.size() > KOPIE.MAX_GEPACKT:
		return
	kopie_ms = Time.get_ticks_msec()
	kopie_n = roh.size()
	sende = {"roh": roh, "an": _empfaenger(), "nr": 0}
	for p in sende.an:
		welt_kopf.rpc_id(p, str(main.prog.welt.id), roh.size(), paket_sha)
	_sag("KOPIE %d Bytes in %d Stücken an %d" % [roh.size(), ceili(roh.size() / float(STUECK)), sende.an.size()])


func _stueck_los() -> void:
	var ab: int = sende.nr * STUECK
	var b: PackedByteArray = sende.roh.slice(ab, ab + STUECK)
	var da := multiplayer.get_peers()
	for p in sende.an:
		if p in da:
			welt_stueck.rpc_id(p, sende.nr, b)
	sende.nr += 1
	if ab + STUECK >= sende.roh.size():
		sende = {}


@rpc("authority", "call_remote", "reliable", 3)
func welt_kopf(id: String, groesse: int, sha: PackedByteArray) -> void:
	empfang = {}
	if KOPIE._re_id.search(id) != null and groesse > 0 and groesse <= KOPIE.MAX_GEPACKT and sha.size() == 32:
		empfang = {"id": id, "groesse": groesse, "sha": sha, "nr": 0, "roh": PackedByteArray()}


@rpc("authority", "call_remote", "reliable", 3)
func welt_stueck(nr: int, b: PackedByteArray) -> void:
	if empfang.is_empty():
		return
	var soll: int = mini(STUECK, empfang.groesse - empfang.nr * STUECK)
	if nr != empfang.nr or b.size() != soll:
		empfang = {}
		return
	empfang.roh.append_array(b)
	empfang.nr += 1
	if empfang.roh.size() == empfang.groesse:
		angekommen = empfang
		empfang = {}


@rpc("any_peer", "call_remote", "reliable", 3)
func kopie_ok() -> void:
	if multiplayer.is_server():
		bestaetigt[multiplayer.get_remote_sender_id()] = true


## Gast: angekommene Kopie im Neben-Thread prüfen und ablegen. sofort = vor dem Rausgehen alles noch fertig machen
func _fertig_pruefen(sofort := false) -> void:
	while true:
		if auftrag >= 0 and (sofort or WorkerThreadPool.is_task_completed(auftrag)):
			WorkerThreadPool.wait_for_task_completion(auftrag)
			auftrag = -1
			_sag("ABGELEGT " + antwort)
			if antwort != "schlecht":
				kopie_da = true
				if angekommen.is_empty() and not sofort:
					kopie_ok.rpc_id(1)
		if auftrag >= 0 or angekommen.is_empty():
			return
		var a := angekommen
		var orte := _orte()
		angekommen = {}
		auftrag = WorkerThreadPool.add_task(func(): antwort = KOPIE.ablegen(a.roh, a.id, a.sha, orte), false, "Welt ablegen")
		if not sofort:
			return


## Wieder am alten Platz. Kammern und Inseln werden dort erst gebaut: so lange fällt man nicht durch den fehlenden Boden (_process)
func _hinstellen(pos: Vector3) -> void:
	main.local_player.position = pos + Vector3(0, 0.3, 0)
	platz = pos
	platz_bis = Time.get_ticks_msec() + PLATZ_MS


func _process(delta: float) -> void:
	_lade_messen()
	if Time.get_ticks_msec() < platz_bis and main.in_game and main.local_player and main.local_player.position.y < platz.y - 0.5 \
			and main._flat(main.local_player.position).distance_to(main._flat(platz)) < 3.0:
		main.local_player.position.y = platz.y + 0.3
		main.local_player.velocity = Vector3.ZERO
	var mp := multiplayer.multiplayer_peer
	if not main.in_game or mp == null:
		_gast_takt(delta)
		return
	if mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_stille(mp)
	if not multiplayer.is_server():
		_gast_takt(delta)
		_hier_takt(delta)
		_fertig_pruefen()
		return
	if auftrag >= 0 and WorkerThreadPool.is_task_completed(auftrag):
		WorkerThreadPool.wait_for_task_completion(auftrag)
		auftrag = -1
		_abschicken()
	stueck_t += delta
	if not sende.is_empty() and stueck_t > (STUECK_PAUSE if delta < 0.04 else 1.0):   # ruckelt es gerade, wartet die Kopie
		stueck_t = 0.0
		_stueck_los()
	_spuren(delta)
	weg_t += delta
	if weg_t > 5.0 and not weg.is_empty():
		weg_t = 0.0
		_weg_takt()


# ---------------------------------------------------------------- Ist der Gast wirklich da? (Host)

## Wartet nur, wenn er noch nicht da ist: eine Bitte kann seinen letzten Schritt überholen. Steht deshalb in den req_*
## immer vor allem, was den Stand prüft oder ändert. Danach gilt main._sender() nicht mehr, also vorher merken.
func war_bei(s: int, ort: Vector3, r: float) -> bool:
	return await war_wo(s, func(p: Vector3) -> bool: return main._flat(p).distance_to(main._flat(ort)) < r + SPIEL)


## passt(Ort) -> bool, für jeden Ort der letzten Sekunden. Der Host selbst darf immer.
func war_wo(s: int, passt: Callable) -> bool:
	if s == 1:
		return true
	var wartet: int = wartende.get(s, 0)
	if wartet >= WARTENDE_MAX:
		return false
	wartende[s] = wartet + 1
	var ja := false
	for i in GEDULD + 1:
		var p = main._player(s)
		if p == null:
			break
		ja = passt.call(p.target_pos) or spur.get(s, []).any(passt)
		if ja or i == GEDULD:
			break
		await get_tree().create_timer(0.25).timeout
	wartende[s] = maxi(0, int(wartende.get(s, 1)) - 1)
	if not ja and s in multiplayer.get_peers():
		_sag("ZU WEIT %s" % main._pname(s))
		main._tell(s, "Dafür bist du zu weit weg.")
	return ja


## Gast: der Ort kommt sicher und in derselben Reihe wie seine Bitten an. So weiß der Gastgeber auch nach einem Funkloch,
## wo er war, als er gefragt hat, selbst wenn er längst weitergefahren ist.
func _hier_takt(delta: float) -> void:
	hier_t += delta
	var lp = main.local_player
	if hier_t < HIER_S or lp == null or lp.position.distance_squared_to(hier_ort) < 1.0:
		return
	ich_bin_hier(false)


## gleich = direkt vor einer Bitte (main._interact): der Gastgeber stellt die Figur sofort dorthin, dann stimmt es auch für alle anderen Prüfungen
func ich_bin_hier(gleich: bool) -> void:
	var lp = main.local_player
	if lp == null or multiplayer.is_server():
		return
	hier_t = 0.0
	hier_ort = lp.position
	req_hier.rpc_id(1, lp.position, gleich)


@rpc("any_peer", "reliable")
func req_hier(ort: Vector3, gleich: bool) -> void:
	var s := multiplayer.get_remote_sender_id()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not ort.is_finite():
		return
	_merke_ort(s, ort)
	if p.stille > 0.0:
		p.stille = 0.0
	if gleich:
		p.position = ort
		p.target_pos = ort


func _merke_ort(s: int, ort: Vector3) -> void:
	var l: Array = spur.get_or_add(s, [])
	l.append(ort)
	if l.size() > SPUR_N:
		l.pop_front()


func _spuren(delta: float) -> void:
	spur_t += delta
	if spur_t < 0.25:
		return
	spur_t = 0.0
	for s in spur.keys():
		if main._player(s) == null:
			spur.erase(s)
			wartende.erase(s)
	for s in multiplayer.get_peers():
		var p = main._player(s)
		if p:
			_merke_ort(s, p.target_pos)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := KOPIE.selbsttest()
	if [0.0, 1.0, 9.0, 40.0].map(lade_geduld) != [LADE_WEG, LADE_KURZ, 22.0, LADE_WEG]:
		f.append("Netzwelt: Geduld beim Laden")
	_marke_schreiben("ABC-234", 999)
	var m := _marke_lesen()
	if m.get("code", "") != "ABC-234" or int(m.get("v", 0)) != 999 or FileAccess.file_exists(MARKE):
		f.append("Netzwelt: Merker fürs Wieder-Hinein")
	welt_kopf("0123456789abcdef", STUECK + 5, KOPIE._sha(PackedByteArray([1])))
	var b := PackedByteArray()
	b.resize(STUECK)
	welt_stueck(0, b)
	welt_stueck(1, b)   # zu groß: alles verwerfen
	if not empfang.is_empty() or not angekommen.is_empty():
		f.append("Netzwelt: zu großes Stück angenommen")
	welt_kopf("0123456789abcdef", KOPIE.MAX_GEPACKT + 1, KOPIE._sha(b))
	if not empfang.is_empty():
		f.append("Netzwelt: zu große Welt angenommen")
	if not KOPIE.kopf_ok(main.prog.get("welt")):
		f.append("Netzwelt: Welt ohne Nummer")
	# Gast weg: nein. Gerade noch da: ja. Kommt erst an: gleich ja. Der Host immer.
	var gast: Node = main._spawn_player(99)
	gast.target_pos = Vector3(500, 0, 0)
	spur[99] = [Vector3(100, 0, 3), Vector3(500, 0, 0)]
	get_tree().create_timer(0.4).timeout.connect(func(): gast.target_pos = Vector3(900, 0, 5))
	var naehe := [await war_bei(1, Vector3(9999, 0, 0), 1.0), await war_bei(99, Vector3(100, 0, 0), 2.0), await war_bei(99, Vector3(900, 0, 0), 2.0), await war_bei(99, Vector3(-300, 0, 0), 2.0), await war_bei(98, Vector3.ZERO, 2.0)]
	_merke_ort(99, Vector3(-700, 0, 0))  # Funkloch: der Ort kommt nach, die Figur ist schon weiter
	if not await war_bei(99, Vector3(-700, 0, 0), 2.0):
		f.append("Netzwelt: sicherer Ort zählt nicht")
	if naehe != [true, true, true, false, false] or int(wartende[99]) != 0:
		f.append("Netzwelt: Nähe beim Host %s %s" % [naehe, wartende])
	gast.free()
	spur.erase(99)
	# Gnom: ohne Auftauchen nichts, danach genau einmal
	var gn: int = int(main.prog.get("gnom", 0))
	var geld: float = main.money
	main.leben.gnom_da.clear()
	main.leben.gnom_zuletzt.clear()
	main.leben.req_gnom(main.SPAWN)
	var ohne: int = int(main.prog.get("gnom", 0)) - gn
	main.leben.req_gnom_da()
	main.leben.req_gnom_da()
	main.leben.req_gnom(main.SPAWN)
	main.leben.req_gnom(main.SPAWN)
	main.leben.req_gnom_da()  # viel zu früh für den nächsten
	main.leben.req_gnom(main.SPAWN)
	if ohne != 0 or int(main.prog.get("gnom", 0)) - gn != (1 if main.unlocked_zone >= 2 else 0):
		f.append("Netzwelt: Gnom zahlt %d ohne, %d mit Auftauchen" % [ohne, int(main.prog.get("gnom", 0)) - gn])
	main.money = geld
	main.leben.gnom_zuletzt.clear()
	var alt := [speicher_ms, kopie_n]
	var takte := []
	for w in [[0, 1.0, 9], [2, 1.0, 9], [2, 40.0, 9], [2, 1.0, GROSS + 1]]:
		speicher_ms = w[1]
		kopie_n = w[2]
		takte.append(speicher_takt(w[0]))
	speicher_ms = alt[0]
	kopie_n = alt[1]
	if takte != [main.AUTOSAVE_SECONDS, TAKT, main.AUTOSAVE_SECONDS, main.AUTOSAVE_SECONDS]:
		f.append("Netzwelt: Takt der Kopien %s" % [takte])
	# Getrennt wird sofort, auch wenn die andere Seite nicht mehr antwortet
	var hier := ENetMultiplayerPeer.new()
	var dort := ENetMultiplayerPeer.new()
	var ab := [0, 0]
	hier.peer_connected.connect(func(id): ab[0] = id)
	hier.peer_disconnected.connect(func(id): ab[1] = id)
	if hier.create_server(main.PORT + 900, 2) == OK and dort.create_client("127.0.0.1", main.PORT + 900) == OK:
		for i in 200:
			if ab[0] == 0:
				hier.poll()
				dort.poll()
				OS.delay_msec(5)
		if ab[0] != 0:
			leitung_kappen(hier, ab[0])
			hier.poll()
			if ab[1] != ab[0]:
				f.append("Netzwelt: tote Leitung bleibt")
			var alt_id: int = ab[0]   # dort antwortet nicht mehr, der Nächste kommt trotzdem herein
			var neu := ENetMultiplayerPeer.new()
			neu.create_client("127.0.0.1", main.PORT + 900)
			for i in 200:
				if ab[0] == alt_id:
					hier.poll()
					neu.poll()
					OS.delay_msec(5)
			if ab[0] == alt_id:
				f.append("Netzwelt: nach einer toten Leitung kommt niemand mehr herein")
			neu.close()
	hier.close()
	dort.close()
	# Holz im Rucksack und in der Karre übersteht Beenden und Laden, genau einmal
	var ich: String = main._pname(1)
	var war := [main.carry_list.get(1, []).duplicate(true), main.holz2.karre_liste.get(1, []).duplicate(true), main.buffs.get(1, {}).duplicate(), main.prog.get("mitnahme")]
	main._set_carry_list(1, [[1, 5.0, 2], [2, 7.5]])
	main.holz2.karre_liste[1] = [[1, 4.0]]
	main.buffs[1] = {"power": Time.get_ticks_msec() / 1000.0 + 90.0, "speed": 0.0}
	main.prog["mitnahme"] = {"Gast": {"sack": [[3, 9.0]]}}
	var stand: Dictionary = JSON.parse_string(JSON.stringify(main.spielstand())).prog.mitnahme
	main._set_carry_list(1, [])
	main.holz2.karre_liste.erase(1)
	main.buffs[1] = {}
	main.prog["mitnahme"] = stand
	mitnahme_geben(1, ich)
	if main.carry_list[1] != [[1, 5.0, 2], [2, 7.5]] or main.holz2.karre_liste.get(1, []) != [[1, 4.0]] or not main._srv_buff(1, "power") or main._srv_buff(1, "speed"):
		f.append("Netzwelt: Holz beim Laden %s %s %s" % [main.carry_list[1], main.holz2.karre_liste.get(1), main.buffs[1]])
	main._set_carry_list(1, [])
	mitnahme_geben(1, ich)
	if not main.carry_list[1].is_empty() or not main.prog.mitnahme.has("Gast") or main.prog.mitnahme.Gast.sack.size() != 1:
		f.append("Netzwelt: Holz doppelt oder vom Gast vergessen")
	# Ein Gast geht: Rucksack und Karre warten auf ihn, nichts fällt zusätzlich auf den Boden
	var lp: Node3D = main.local_player
	lp.set_meta("drin", true)
	main._set_carry_list(1, [[1, 5.0]])
	main.holz2.karre_liste[1] = [[2, 4.0], [2, 4.0]]
	gast_weg(1, lp)
	lp.remove_meta("drin")
	var da: Dictionary = main.prog.mitnahme.get(ich, {})
	if da.get("sack", []).size() != 1 or da.get("karre", []).size() != 2 or main.holz2.karre_liste.has(1):
		f.append("Netzwelt: Gast geht mit Holz %s" % da)
	main._set_carry_list(1, war[0])
	main.holz2.karre_liste[1] = war[1]
	main.buffs[1] = war[2]
	main.prog.erase("mitnahme")
	if war[3] != null:
		main.prog["mitnahme"] = war[3]
	return f
