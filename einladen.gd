extends Node
## Freunden beitreten: ein einziger Code, eine Liste der letzten Freunde, Spiele im eigenen WLAN erscheinen von allein.

signal stand(text: String, laeuft: bool)   # Fortschritt beim Beitreten; laeuft=false: fertig oder gescheitert
signal freunde_neu                         # Liste unten hat sich geändert

const DATEI := "user://freunde.cfg"
const MERKEN := 8
const VERMITTLUNG := preload("res://vermittlung.gd")

var main: Node
var gemerkt: Array = []    # [{name, code}], zuletzt gespielt zuerst
var ziel := ""             # Code, mit dem gerade verbunden wird
var alt := ""
var netz: Node             # Vermittlung übers Internet; leer = nur direkte Wege
var code := ""             # der eigene, bleibt immer gleich
var online := {}           # Code -> was der Host gerade meldet
var suche := 0
var gewaehlt := false      # hat den Schalter selbst angefasst: dann bleibt es dabei


func _ready() -> void:
	var cf := ConfigFile.new()
	preload("res://speicher.gd").cfg_lesen(cf, DATEI)
	code = str(cf.get_value("freunde", "mein", ""))
	var a = cf.get_value("freunde", "liste", [])
	if typeof(a) != TYPE_ARRAY:
		return
	for f in a:
		if typeof(f) == TYPE_DICTIONARY and _gueltig(str(f.get("code", ""))):
			gemerkt.append({"name": str(f.get("name", "?")).left(20), "code": sauber(str(f.code))})
	gewaehlt = bool(cf.get_value("freunde", "internet_wahl", false))
	if bool(cf.get_value("freunde", "internet", false)):
		internet(true)


## Update 213 (Adrian: "nur die App die das schon können soll"): wer das Freunde-Fenster öffnet, kann sofort übers Internet spielen.
## Wer allein spielt und es nie öffnet, fragt weiter keinen fremden Server. Testläufe auch nicht.
func von_selbst() -> void:
	if netz == null and not gewaehlt and DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		internet(true)


## Schalter im Freunde-Fenster. Aus: das Spiel fragt keinen fremden Server.
func internet(an: bool) -> void:
	if an == (netz != null):
		return
	abbrechen()
	online.clear()
	if an:
		netz = VERMITTLUNG.new()
		add_child(netz)
		netz.host_gefunden.connect(_host_meldet)
		if not _netz_code(code):
			code = VERMITTLUNG.neuer_code()
	else:
		netz.queue_free()
		netz = null
	_sichern()


## Freunde-Fenster offen: wer von den gemerkten Freunden spielt gerade?
func nachsehen() -> void:
	var c := gemerkt.map(func(f): return str(f.code).replace("-", "")).filter(_netz_code)
	if netz and not c.is_empty():
		netz.beobachten(c)


## Leer, bis die eigene Welt läuft und der Router geantwortet hat. Der erste passende gilt für alle:
## Internet, sonst Radmin VPN, sonst WLAN.
func mein_code() -> String:
	if netz:
		return main.SPRACHE.geheimcode(sauber(code))
	if main.upnp_status == "" or main.upnp_thread != null:
		return ""
	if main.internet_ip != "":
		return main.SPRACHE.geheimcode(main.ip_to_code(main.internet_ip))
	var ips: Array = Array(main._local_ips())
	ips.sort_custom(func(a, b): return _rang(a) < _rang(b))
	return main.SPRACHE.geheimcode(main.ip_to_code(ips[0])) if not ips.is_empty() else ""


## Nur im Internet erreichbare Adressen: manche Anbieter geben dem Router selbst nur eine interne
static func oeffentlich(ip: String) -> bool:
	var t := ip.split(".")
	if t.size() != 4:
		return false
	var a := t[0].to_int()
	var b := t[1].to_int()
	return not (a in [0, 10, 127] or (a == 172 and b >= 16 and b < 32) or (a == 192 and b == 168) or (a == 169 and b == 254) or (a == 100 and b >= 64 and b < 128))


static func _rang(ip: String) -> int:
	return 0 if ip.begins_with("26.") else 1 if ip.begins_with("192.168.") else 2 if ip.begins_with("10.") else 3


## "kq3 7xba" wird "KQ3-7XBA"
static func sauber(t: String) -> String:
	var c := t.strip_edges().to_upper().replace("-", "").replace(" ", "")
	return c.left(3) + "-" + c.right(-3) if c.length() in [6, 7] else t.strip_edges()


## [{code, name, an (gerade im WLAN gesehen), spieler, version}], wer gerade spielt zuerst
func freunde() -> Array:
	var out := []
	var da := {}
	for ip in main.lan_games:
		var g: Array = main.lan_games[ip]
		da[g[0]] = true
		out.append({"code": ip, "name": g[0], "an": true, "spieler": g[1], "version": g[3]})
	for f in gemerkt:
		if not da.has(f.name):
			var o: Dictionary = online.get(str(f.code).replace("-", ""), {})
			out.append({"code": f.code, "name": f.name, "an": not o.is_empty(), "spieler": int(o.get("s", 0)), "version": int(o.get("v", 0))})
	for f in out:
		main.SPRACHE.person(f.name)
		main.SPRACHE.geheimcode(f.code)
	return out


func vergessen(code: String) -> void:
	gemerkt = gemerkt.filter(func(f): return f.code != code)
	_sichern()
	freunde_neu.emit()


## Nach dem Beitreten, sobald der Name des Hosts bekannt ist
func merken(wer: String, code: String) -> void:
	if wer == "" or not _gueltig(code):
		return
	gemerkt = gemerkt.filter(func(f): return f.name != wer and f.code != code)
	gemerkt.push_front({"name": wer.left(20), "code": code})
	gemerkt = gemerkt.slice(0, MERKEN)
	_sichern()


func _sichern() -> void:
	var cf := ConfigFile.new()
	cf.set_value("freunde", "mein", code)
	cf.set_value("freunde", "liste", gemerkt)
	cf.set_value("freunde", "internet", netz != null)
	cf.set_value("freunde", "internet_wahl", gewaehlt)
	preload("res://speicher.gd").cfg_schreiben(cf, DATEI)


## Die festen Codes haben 6 Zeichen, die alten (eine verpackte Internet-Adresse) 7
static func _netz_code(c: String) -> bool:
	c = c.to_upper().replace("-", "").replace(" ", "")
	if c.length() != 6:
		return false
	for x in c:
		if not x in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789":
			return false
	return true


func _gueltig(c: String) -> bool:
	return main.code_to_ip(c) != "" or _netz_code(c)


func anbieten(peer: ENetMultiplayerPeer) -> void:
	if netz:
		netz.anbieten(code, peer, func(): return {"n": main.my_name, "s": main.players_node.get_child_count(), "v": main.VERSION, "l": Array(main._local_ips()), "p": main.PORT})


func _host_meldet(c: String, d: Dictionary) -> void:
	if d.is_empty():
		online.erase(c)
	else:
		online[c] = d
	pruefen()


func _netz_beitreten(c: String) -> void:
	suche += 1
	var ich := suche
	stand.emit("Suche deinen Freund ...", true)
	online.erase(c)
	netz.schluss()
	await netz.beobachten([c])
	var bis := Time.get_ticks_msec() + 6000
	while not online.has(c) and Time.get_ticks_msec() < bis:
		await get_tree().process_frame
	if ich != suche:
		return
	if not online.has(c):
		stand.emit("Dein Freund spielt gerade nicht, oder der Code stimmt nicht.", false)
		return
	var d: Dictionary = online[c]
	if int(d.get("v", 0)) != main.VERSION:
		main.netzwelt.version_anders(int(d.get("v", 0)), ziel, main.SPEICHER.spieler_name(str(d.get("n", "?"))))
		return
	stand.emit("Gefunden! Ich gehe zu %s ..." % main.SPEICHER.spieler_name(str(d.get("n", "?"))), true)
	var weg: Array = await netz.weg_suchen(c, d, Array(main._local_ips()))
	if ich != suche:
		return
	if weg.is_empty() or not main._join(weg[0], weg[1], weg[2]):
		stand.emit("Ich finde keinen Weg zu deinem Freund. Probiert es gleich noch einmal.", false)


## Vom Spiel im WLAN gemeldet: Liste nur neu zeigen, wenn sich etwas geändert hat
func pruefen() -> void:
	var jetzt := str(freunde())
	if jetzt != alt:
		alt = jetzt
		freunde_neu.emit()


## code: Freundes-Code oder IP
func beitreten(code: String) -> void:
	if netz == null and _netz_code(code):
		stand.emit("Mit diesem Code geht es über das Internet. Mach unten den Schalter an, dann klappt es.", false)
		return
	if netz and _netz_code(code):
		ziel = sauber(code)
		for g in main.lan_games:
			if main.lan_games[g][2] == ziel:
				code = g
		if _netz_code(code):
			_netz_beitreten(ziel.replace("-", ""))
			return
	var ip := code.strip_edges()
	if ip.is_valid_ip_address():
		ziel = main.ip_to_code(ip)
		for g in main.lan_games:
			if g == ip and str(main.lan_games[g][2]) != "":
				ziel = main.lan_games[g][2]   # sein Code gilt auch von woanders
	else:
		ziel = sauber(ip)
		ip = main.code_to_ip(ziel)
		if ip == "":
			stand.emit("Den Code gibt es nicht. Er sieht so aus: ABC-DEFG", false)
			return
		for g in main.lan_games:
			if main.lan_games[g][2] == ziel:   # im selben WLAN geht es direkt
				ip = g
	var g: Array = main.lan_games.get(ip, [])
	if not g.is_empty() and int(g[3]) > 0 and int(g[3]) != main.VERSION:
		main.netzwelt.version_anders(int(g[3]), ziel, str(g[0]))
		return
	stand.emit("Ich gehe zu deinem Freund ...", true)
	if not main._join(ip):
		stand.emit("Das hat nicht geklappt. Prüfe den Code noch einmal.", false)


func abbrechen() -> void:
	suche += 1
	main.join_token += 1
	if main.multiplayer.multiplayer_peer and not main.in_game:
		main.multiplayer.multiplayer_peer.close()
		main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	stand.emit("", false)


func selbsttest() -> Array:
	var f := []
	for ip in ["93.184.216.34", "26.1.2.3"]:
		if main.code_to_ip(sauber(main.ip_to_code(ip).to_lower().replace("-", " "))) != ip:
			f.append("Einladen: Code für %s stimmt nicht" % ip)
	var brief := VERMITTLUNG.zu("ABC234", {"a": "1.2.3.4:5"})
	if VERMITTLUNG.auf("ABC234", brief) != {"a": "1.2.3.4:5"} or not VERMITTLUNG.auf("ABC235", brief).is_empty() or not _netz_code(VERMITTLUNG.neuer_code()):
		f.append("Einladen: Internet-Code passt nicht")
	if netz:
		f.append("Einladen: Internet ist ohne Schalter an")
	if oeffentlich("100.70.1.1") or oeffentlich("192.168.0.2") or not oeffentlich("93.184.216.34"):
		f.append("Einladen: Internet-Adresse falsch erkannt")
	return f
