extends Node
## Bringt zwei Spieler übers Internet zusammen, ohne Einstellung am Router.
## 1. Der Host hinterlegt unter seinem Code verschlüsselt, wo er zu finden ist (MQTT, zwei Anbieter zur Sicherheit).
## 2. Beide schicken sich gleichzeitig Pakete, dann lassen beide Router die Antworten herein.
## 3. Klappt das nicht, laufen die Pakete über einen Weiterleiter (noray).
## Das Spiel selbst merkt davon nichts, es bleibt bei ENet auf demselben Anschluss.

signal gast_gefunden(daten: Dictionary)
signal host_gefunden(code: String, daten: Dictionary)

static var POST := ["broker.hivemq.com", "broker.emqx.io"]
static var STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]
static var WEITER := "tomfol.io"
const WEITER_PORT := 8890
const WEITER_MELDEN := 8809
const KLOPF := "DSLOCH"                # für ENet kein gültiges Paket, es wirft ihn weg
const ZEICHEN := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var log_an := "--netzlog" in OS.get_cmdline_user_args()
var aussen := ""                       # "ip:port", wie das Internet diesen Anschluss sieht
var oid := ""
var pid := ""
var weiter_ip := ""
var stun_ip := ""
var stun_port := 0
var relais_port := 0                   # vom Weiterleiter für diese Verbindung zugeteilt
var tcp: StreamPeerTCP
var tcp_rest := ""
var briefe: Array = []                 # offene MQTT-Verbindungen
var ziele := {}                        # "ip:port" -> Zeit, bis wann geklopft wird (Host)
var host_peer: ENetMultiplayerPeer
var mein := ""
var info := Callable()                 # Host: liefert, was andere wissen dürfen (Name, Spieler, Version)
var klopf_t := 0.0
var wach_t := 0.0
var melde_t := 0.0


## Prüfen auf einem Rechner: DS_NETZ=127.0.0.1 lenkt alle Dienste um (werkzeug/netzprobe.py)
static func _static_init() -> void:
	var ort := OS.get_environment("DS_NETZ")
	if ort != "":
		POST = [ort]
		STUN = [[ort, 3478]]
		WEITER = ort


func _sag(t: String) -> void:
	if log_an:
		print("NETZ ", t)


static func neuer_code() -> String:
	var b := Crypto.new().generate_random_bytes(6)
	var c := ""
	for x in b:
		c += ZEICHEN[x % 32]
	return c


# ---------------------------------------------------------------- Verschlüsselung

static func _schluessel(code: String) -> PackedByteArray:
	return ("dschungelsaege-schloss-" + code).sha256_buffer()


static func _thema(code: String) -> String:
	return "dschungelsaege/" + ("dschungelsaege-tuer-" + code).sha256_text().left(32)


static func zu(code: String, daten: Dictionary) -> PackedByteArray:
	var roh := ("DS1" + JSON.stringify(daten)).to_utf8_buffer()
	var fehlt := 16 - roh.size() % 16
	for i in fehlt:
		roh.append(fehlt)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _schluessel(code), iv)
	var out := iv + aes.update(roh)
	aes.finish()
	return out


static func auf(code: String, paket: PackedByteArray) -> Dictionary:
	if paket.size() < 32 or paket.size() > 4096 or paket.size() % 16 != 0:
		return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _schluessel(code), paket.slice(0, 16))
	var roh := aes.update(paket.slice(16))
	aes.finish()
	var fehlt := roh[-1]
	if fehlt < 1 or fehlt > 16 or roh.slice(0, 3) != "DS1".to_utf8_buffer():
		return {}
	var d = JSON.parse_string(roh.slice(3, roh.size() - fehlt).get_string_from_utf8())
	return d if typeof(d) == TYPE_DICTIONARY else {}


# ---------------------------------------------------------------- Kleiner MQTT-Briefkasten

class Brief extends RefCounted:
	var strom := StreamPeerTCP.new()
	var name := ""
	var letzter := PackedByteArray()   # Themen-Paket, falls die Verbindung abreißt: "ich bin weg"
	var bereit := false
	var puffer := PackedByteArray()
	var warten: Array = []
	var ping := 0.0
	var tot := false

	static func text(s: String) -> PackedByteArray:
		var b := s.to_utf8_buffer()
		return PackedByteArray([b.size() >> 8, b.size() & 255]) + b

	static func paket(art: int, inhalt: PackedByteArray) -> PackedByteArray:
		var kopf := PackedByteArray([art])
		var n := inhalt.size()
		while true:
			var x := n % 128
			n /= 128
			kopf.append(x | (128 if n > 0 else 0))
			if n == 0:
				break
		return kopf + inhalt

	func start(ip: String, port: int, weg_thema: String) -> void:
		strom.connect_to_host(ip, port)
		var wer := "ds" + Crypto.new().generate_random_bytes(8).hex_encode()
		var fahne := 2 | (4 | 32 if weg_thema != "" else 0)
		var p := text("MQTT") + PackedByteArray([4, fahne, 0, 30]) + text(wer)
		if weg_thema != "":
			p += text(weg_thema) + PackedByteArray([0, 0])
		warten = [paket(0x10, p)]

	func senden(p: PackedByteArray) -> void:
		if bereit:
			strom.put_data(p)
		else:
			warten.append(p)

	func hoeren(thema: String) -> void:
		senden(paket(0x82, PackedByteArray([0, 1]) + text(thema) + PackedByteArray([0])))

	func schicken(thema: String, inhalt: PackedByteArray, merken: bool) -> void:
		senden(paket(0x31 if merken else 0x30, text(thema) + inhalt))

	## Gibt neue Briefe als [[Thema, Inhalt], ...] zurück
	func tick(delta: float) -> Array:
		var neu := []
		strom.poll()
		if strom.get_status() in [StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE]:
			tot = true
			return neu
		if strom.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return neu
		if not warten.is_empty() and not bereit and puffer.is_empty() and ping == 0.0:
			strom.set_no_delay(true)
			strom.put_data(warten.pop_front())   # Anmeldung
		ping += delta
		if ping > 15.0:
			ping = 0.001
			strom.put_data(PackedByteArray([0xC0, 0]))
		var n := strom.get_available_bytes()
		if n > 0:
			puffer += strom.get_data(n)[1]
		while puffer.size() >= 2:
			var laenge := 0
			var mal := 1
			var i := 1
			while i < puffer.size() and i < 5:
				laenge += (puffer[i] & 127) * mal
				mal *= 128
				i += 1
				if puffer[i - 1] < 128:
					break
			if puffer[i - 1] >= 128 or puffer.size() < i + laenge:
				if laenge > 65536:
					tot = true
				break
			var art := puffer[0] >> 4
			var b := puffer.slice(i, i + laenge)
			puffer = puffer.slice(i + laenge)
			if art == 2 and b.size() >= 2:
				if b[1] != 0:
					tot = true
					return neu
				bereit = true
				for p in warten:
					strom.put_data(p)
				warten.clear()
			elif art == 3 and b.size() >= 2:
				var t := (b[0] << 8) + b[1]
				if b.size() >= 2 + t:
					neu.append([b.slice(2, 2 + t).get_string_from_utf8(), b.slice(2 + t)])
		return neu


var codes := {}                        # Thema -> Code


func _post_auf(weg_thema := "") -> void:
	for wo in POST:
		var ip := await _adresse(wo)
		if ip == "":
			continue
		var b := Brief.new()
		b.name = wo
		b.start(ip, 1883, weg_thema)
		briefe.append(b)
		_sag("Post " + wo)


func _alle(tun: Callable) -> void:
	for b in briefe:
		if not b.tot:
			tun.call(b)


# ---------------------------------------------------------------- Helfer

func _adresse(wo: String) -> String:
	if wo.is_valid_ip_address():
		return wo
	var id := IP.resolve_hostname_queue_item(wo, IP.TYPE_IPV4)
	var bis := Time.get_ticks_msec() + 3000
	while IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_WAITING and Time.get_ticks_msec() < bis:
		await get_tree().process_frame
	var ip := IP.get_resolve_item_address(id) if IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(id)
	return ip


static func _frage() -> PackedByteArray:
	return PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]) + Crypto.new().generate_random_bytes(12)


static func _antwort(p: PackedByteArray) -> String:
	if p.size() < 20 or p[0] != 1 or p[1] != 1:
		return ""
	var i := 20
	while i + 4 <= p.size():
		var art := (p[i] << 8) + p[i + 1]
		var n := (p[i + 2] << 8) + p[i + 3]
		if art == 0x20 and n >= 8 and i + 12 <= p.size() and p[i + 5] == 1:
			var port := ((p[i + 6] << 8) + p[i + 7]) ^ 0x2112
			return "%d.%d.%d.%d:%d" % [p[i + 8] ^ 0x21, p[i + 9] ^ 0x12, p[i + 10] ^ 0xA4, p[i + 11] ^ 0x42, port]
		i += 4 + n + (4 - n % 4) % 4
	return ""


static func _wohin(udp: PacketPeerUDP, ip: String, port: int, p: PackedByteArray) -> void:
	if udp.set_dest_address(ip, port) == OK:
		udp.put_packet(p)


static func _paar(a: String) -> Array:
	var ip := a.get_slice(":", 0)
	var port := a.get_slice(":", 1).to_int()
	return [ip, port] if ip.is_valid_ip_address() and port > 0 and port < 65536 else []


## Eigene Adresse von außen und Anmeldung beim Weiterleiter, höchstens "dauer" Millisekunden
func _umsehen(udp: PacketPeerUDP, dauer: int) -> void:
	aussen = ""
	oid = ""
	pid = ""
	relais_port = 0
	tcp_rest = ""
	var bis := Time.get_ticks_msec() + dauer
	var orte := []
	for s in STUN:
		var ip := await _adresse(s[0])
		if ip != "":
			orte.append([ip, s[1]])
	if weiter_ip == "":
		weiter_ip = await _adresse(WEITER)
	tcp = null
	if weiter_ip != "":
		tcp = StreamPeerTCP.new()
		tcp.connect_to_host(weiter_ip, WEITER_PORT)
	var gefragt := false
	var gemeldet := weiter_ip == ""
	var naechst := 0
	while Time.get_ticks_msec() < bis and (aussen == "" or not gemeldet):
		if tcp:
			tcp.poll()
			if tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED and not gefragt:
				gefragt = true
				tcp.put_data("register-host\n".to_utf8_buffer())
			_weiter_lesen()
		if Time.get_ticks_msec() > naechst:
			naechst = Time.get_ticks_msec() + 250
			if aussen == "":
				for o in orte:
					_wohin(udp, o[0], o[1], _frage())
			if pid != "" and not gemeldet:
				_wohin(udp, weiter_ip, WEITER_MELDEN, pid.to_utf8_buffer())
		while udp.get_available_packet_count() > 0:
			var p := udp.get_packet()
			var von := udp.get_packet_ip()
			if von == weiter_ip and p.get_string_from_ascii() == "OK":
				gemeldet = true
			elif _antwort(p) != "":
				aussen = _antwort(p)
				stun_ip = von
				stun_port = udp.get_packet_port()
		await get_tree().process_frame
	if not gemeldet:
		oid = ""
	_sag("außen %s, Weiterleiter %s" % [aussen, "bereit" if oid != "" else "fehlt"])


func _weiter_lesen() -> void:
	if tcp == null or tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var n := tcp.get_available_bytes()
	if n > 0:
		tcp_rest += (tcp.get_data(n)[1] as PackedByteArray).get_string_from_utf8()
	while tcp_rest.contains("\n"):
		var z := tcp_rest.get_slice("\n", 0).strip_edges()
		tcp_rest = tcp_rest.substr(tcp_rest.find("\n") + 1)
		var wert := z.get_slice(" ", 1)
		match z.get_slice(" ", 0):
			"set-oid": oid = wert
			"set-pid": pid = wert
			"connect-relay":
				relais_port = wert.to_int()
				_sag("Weiterleiter gibt Anschluss %d" % relais_port)
				if host_peer:
					ziele["%s:%d" % [weiter_ip, relais_port]] = Time.get_ticks_msec() + 8000


# ---------------------------------------------------------------- Host

## Vor create_server: danach gehört der Anschluss ENet
func vorbereiten(port: int) -> void:
	schluss()   # Nachsehen im Menü ist vorbei
	var udp := PacketPeerUDP.new()
	if udp.bind(port, "0.0.0.0") != OK:
		return
	await _umsehen(udp, 2500)
	udp.close()


func anbieten(code: String, peer: ENetMultiplayerPeer, wer: Callable) -> void:
	mein = code
	host_peer = peer
	info = wer
	var t := _thema(code)
	codes[t + "/g"] = code
	await _post_auf(t + "/h")
	_alle(func(b): b.hoeren(t + "/g"))
	melde_t = 0.0


func _host_tick(delta: float) -> void:
	var leitung := host_peer.host
	if leitung == null:
		return
	klopf_t -= delta
	if klopf_t <= 0.0:
		klopf_t = 0.15
		for z in ziele.keys():
			if Time.get_ticks_msec() > ziele[z]:
				ziele.erase(z)
				continue
			var a := _paar(z)
			leitung.socket_send(a[0], a[1], KLOPF.to_utf8_buffer())
	wach_t -= delta
	if wach_t <= 0.0:   # sonst macht der Router die Tür nach einer halben Minute wieder zu
		wach_t = 10.0
		if stun_ip != "":
			leitung.socket_send(stun_ip, stun_port, _frage())
		if pid != "" and weiter_ip != "":
			leitung.socket_send(weiter_ip, WEITER_MELDEN, pid.to_utf8_buffer())
	melde_t -= delta
	if melde_t <= 0.0:
		melde_t = 20.0
		var d: Dictionary = info.call()
		d.merge({"a": aussen, "o": oid})
		var brief := zu(mein, d)
		_alle(func(b): b.schicken(_thema(mein) + "/h", brief, true))


# ---------------------------------------------------------------- Gast

## Schaut nach, wer von diesen Codes gerade spielt: host_gefunden (leere Daten: nicht mehr da)
func beobachten(liste: Array) -> void:
	if briefe.is_empty():
		await _post_auf()
	for c in liste:
		var t := _thema(c) + "/h"
		if not codes.has(t):
			codes[t] = c
			_alle(func(b): b.hoeren(t))


## Liefert [ip, port, eigener Anschluss] oder [] wenn kein Weg gefunden wurde
func weg_suchen(code: String, daten: Dictionary, lokale: Array) -> Array:
	var udp := PacketPeerUDP.new()
	if udp.bind(0, "0.0.0.0") != OK:
		return []
	var eigen := udp.get_local_port()
	await _umsehen(udp, 2500)
	var brief := zu(code, {"a": aussen, "l": lokale, "p": eigen})
	var wege := []
	if not "--nurrelais" in OS.get_cmdline_user_args():
		for a in [str(daten.get("a", ""))] + (daten.get("l", []) as Array).slice(0, 8).map(func(x): return "%s:%d" % [x, int(daten.get("p", 0))]):
			if not _paar(a).is_empty():
				wege.append(_paar(a))
	var start := Time.get_ticks_msec()
	var naechst := 0
	var gesagt := 0
	var gebeten := false
	var gefunden := []
	while Time.get_ticks_msec() - start < 10000 and gefunden.is_empty():
		var jetzt := Time.get_ticks_msec()
		if jetzt > gesagt and not wege.is_empty():
			gesagt = jetzt + 1500
			_alle(func(b): b.schicken(_thema(code) + "/g", brief, false))
		if jetzt > naechst:
			naechst = jetzt + 150
			for w in wege:
				_wohin(udp, w[0], w[1], KLOPF.to_utf8_buffer())
			if relais_port > 0:
				_wohin(udp, weiter_ip, relais_port, KLOPF.to_utf8_buffer())
		if jetzt - start > (4000 if not wege.is_empty() else 0) and not gebeten and oid != "" and str(daten.get("o", "")) != "":
			gebeten = true
			tcp.put_data(("connect-relay %s\n" % str(daten.o)).to_utf8_buffer())
		if tcp:
			tcp.poll()
			_weiter_lesen()
		while udp.get_available_packet_count() > 0:
			var p := udp.get_packet()
			if p.get_string_from_ascii() == KLOPF:
				gefunden = [udp.get_packet_ip(), udp.get_packet_port(), eigen]
				break
		await get_tree().process_frame
	udp.close()
	_sag("Weg: %s nach %d ms" % [str(gefunden), Time.get_ticks_msec() - start])
	return gefunden


# ---------------------------------------------------------------- Gemeinsam

func _process(delta: float) -> void:
	for b in briefe:
		if b.tot:
			continue
		for x in b.tick(delta):
			var code: String = codes.get(x[0], "")
			if code == "":
				continue
			var d := auf(code, x[1])
			if x[0].ends_with("/h"):
				host_gefunden.emit(code, d)
			elif host_peer and not d.is_empty():
				_gast(d)
	if host_peer:
		if tcp:
			tcp.poll()
			_weiter_lesen()
		_host_tick(delta)


func _gast(d: Dictionary) -> void:
	_sag("Gast klopft: " + str(d))
	var bis := Time.get_ticks_msec() + 6000
	var lokal = d.get("l", [])
	var orte := [str(d.get("a", ""))]
	if typeof(lokal) == TYPE_ARRAY:
		for x in lokal.slice(0, 8):
			orte.append("%s:%d" % [x, int(d.get("p", 0))])
	for o in orte:
		if not _paar(o).is_empty() and ziele.size() < 40:
			ziele[o] = bis


func schluss() -> void:
	if host_peer and mein != "":
		_alle(func(b): if b.bereit: b.schicken(_thema(mein) + "/h", PackedByteArray(), true))
	for b in briefe:
		b.strom.disconnect_from_host()
	briefe.clear()
	codes.clear()
	host_peer = null
	if tcp:
		tcp.disconnect_from_host()
		tcp = null


func _exit_tree() -> void:
	schluss()
