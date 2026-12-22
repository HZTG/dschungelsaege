extends Node
## Freunden beitreten: ein einziger Code, eine Liste der letzten Freunde, Spiele im eigenen WLAN erscheinen von allein.

signal stand(text: String, laeuft: bool)   # Fortschritt beim Beitreten; laeuft=false: fertig oder gescheitert
signal freunde_neu                         # Liste unten hat sich geändert

const DATEI := "user://freunde.cfg"
const MERKEN := 8

var main: Node
var gemerkt: Array = []    # [{name, code}], zuletzt gespielt zuerst
var ziel := ""             # Code, mit dem gerade verbunden wird
var alt := ""


func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(DATEI) != OK:
		return
	var a = cf.get_value("freunde", "liste", [])
	if typeof(a) != TYPE_ARRAY:
		return
	for f in a:
		if typeof(f) == TYPE_DICTIONARY and main.code_to_ip(str(f.get("code", ""))) != "":
			gemerkt.append({"name": str(f.get("name", "?")).left(20), "code": sauber(str(f.code))})


## Leer, bis die eigene Welt läuft und der Router geantwortet hat. Der erste passende gilt für alle:
## Internet, sonst Radmin VPN, sonst WLAN.
func mein_code() -> String:
	if main.upnp_status == "" or main.upnp_thread != null:
		return ""
	if main.internet_ip != "":
		return main.ip_to_code(main.internet_ip)
	var ips: Array = Array(main._local_ips())
	ips.sort_custom(func(a, b): return _rang(a) < _rang(b))
	return main.ip_to_code(ips[0]) if not ips.is_empty() else ""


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
	return c.left(3) + "-" + c.right(-3) if c.length() == 7 else t.strip_edges()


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
			out.append({"code": f.code, "name": f.name, "an": false, "spieler": 0, "version": 0})
	return out


func vergessen(code: String) -> void:
	gemerkt = gemerkt.filter(func(f): return f.code != code)
	_sichern()
	freunde_neu.emit()


## Nach dem Beitreten, sobald der Name des Hosts bekannt ist
func merken(wer: String, code: String) -> void:
	if wer == "" or main.code_to_ip(code) == "":
		return
	gemerkt = gemerkt.filter(func(f): return f.name != wer and f.code != code)
	gemerkt.push_front({"name": wer.left(20), "code": code})
	gemerkt = gemerkt.slice(0, MERKEN)
	_sichern()


func _sichern() -> void:
	var cf := ConfigFile.new()
	cf.set_value("freunde", "liste", gemerkt)
	cf.save(DATEI)


## Vom Spiel im WLAN gemeldet: Liste nur neu zeigen, wenn sich etwas geändert hat
func pruefen() -> void:
	var jetzt := str(freunde())
	if jetzt != alt:
		alt = jetzt
		freunde_neu.emit()


## code: Freundes-Code oder IP
func beitreten(code: String) -> void:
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
	stand.emit("Ich gehe zu deinem Freund ...", true)
	if not main._join(ip):
		stand.emit("Das hat nicht geklappt. Prüfe den Code noch einmal.", false)


func abbrechen() -> void:
	main.join_token += 1
	if main.multiplayer.multiplayer_peer and not main.in_game:
		main.multiplayer.multiplayer_peer.close()
		main.multiplayer.multiplayer_peer = null
	stand.emit("", false)


func selbsttest() -> Array:
	var f := []
	for ip in ["93.184.216.34", "26.1.2.3"]:
		if main.code_to_ip(sauber(main.ip_to_code(ip).to_lower().replace("-", " "))) != ip:
			f.append("Einladen: Code für %s stimmt nicht" % ip)
	if oeffentlich("100.70.1.1") or oeffentlich("192.168.0.2") or not oeffentlich("93.184.216.34"):
		f.append("Einladen: Internet-Adresse falsch erkannt")
	return f
