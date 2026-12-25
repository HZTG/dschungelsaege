extends RefCounted
## Wo die Updates liegen: mehrere Adressen für version.json, der Reihe nach gefragt. Fällt eine weg (Repo privat, umgezogen), kommt die nächste dran.
## Steht in version.json ein "neu" mit einer erlaubten Adresse, merkt sich das Spiel den Ort und fragt ihn mit. Der Umzug: plan/vollversion/umzug.md

const ALT := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/update/version.json"
const KUENFTIG := "https://github.com/HZTG/dschungelsaege-spiel/releases/latest/download/version.json"  # gibt es noch nicht, bis dahin 404
const PROBE_HAUS := "http://127.0.0.1:"

static var zettel := "user://update_ort.txt"
static var probe := OS.get_environment("DS_UPDATE_API")  # nur zum Testen: Adressen auf dem eigenen Rechner, mit Leerzeichen getrennt


## Nur https und nur unsere eigenen Ablagen bei GitHub. GitHub leitet Anhänge selbst zu seinem Speicher weiter.
static func erlaubt(url: String) -> bool:
	if probe != "" and url.begins_with(PROBE_HAUS):
		return true
	return not url.contains("..") and RegEx.create_from_string("^https://(raw\\.githubusercontent\\.com|github\\.com)/HZTG/[A-Za-z0-9._/-]+\\z").search(url) != null


static func adressen() -> Array:
	var fest := Array(probe.split(" ")) if probe != "" else [ALT, KUENFTIG]
	var gemerkt := FileAccess.get_file_as_string(zettel).strip_edges() if FileAccess.file_exists(zettel) else ""
	if erlaubt(gemerkt) and not gemerkt in fest:
		fest.insert(1, gemerkt)
	return fest


## Die neueste Fassung: {"version": Nummer, "pck": Adresse}, leer = niemand hat geantwortet (offline). Die erste brauchbare Antwort gilt,
## zeigt sie auf einen neuen Ort, wird der auch noch gefragt.
static func suchen(eltern: Node) -> Dictionary:
	var beste := {}
	var offen := adressen()
	var gefragt := []
	while not offen.is_empty() and gefragt.size() < 6:
		var wo: String = offen.pop_front()
		gefragt.append(wo)
		var da := await _fragen(eltern, wo)
		if da.is_empty():
			continue
		if da.version > beste.get("version", 0):
			beste = da
		offen.clear()
		if da.neu != "" and not da.neu in gefragt:
			var f := FileAccess.open(zettel, FileAccess.WRITE)
			if f:
				f.store_string(da.neu)
				f.close()
			offen.append(da.neu)
	return beste


static func _fragen(eltern: Node, wo: String) -> Dictionary:
	var http := HTTPRequest.new()
	eltern.add_child(http)
	http.timeout = 8.0
	http.process_mode = Node.PROCESS_MODE_ALWAYS  # "Update suchen" geht auch in der Pause
	if http.request(wo + "?t=%d" % Time.get_unix_time_from_system()) != OK:
		http.queue_free()
		return {}
	var res: Array = await http.request_completed
	http.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return {}
	var j := JSON.new()  # nicht parse_string: eine Anmeldeseite im Hotel ist kein Fehler fürs Protokoll
	var data = j.data if j.parse(res[3].get_string_from_utf8()) == OK else null
	if not data is Dictionary or int(data.get("version", 0)) <= 0 or not erlaubt(str(data.get("pck", ""))):
		return {}
	var neu := str(data.get("neu", ""))
	return {"version": int(data.version), "pck": str(data.pck), "neu": neu if erlaubt(neu) else ""}


## Der Umzug im Kleinen (siehe umzug.md), mit einem Server auf dem eigenen Rechner: alte Adresse weg, neuer Ort, fremde Adresse, kaputte Datei.
static func selbsttest(main: Node) -> Array:
	var f := []
	var merk := [zettel, probe, main.update_neu, main.update_url, main.update_liegt]
	probe = ""
	for u in [ALT, KUENFTIG, "https://github.com/HZTG/dschungelsaege-spiel/releases/download/v194/game.pck"]:
		if not erlaubt(u):
			f.append("ablage: eigene Adresse abgelehnt: " + u)
	for u in ["", ALT.replace("https", "http"), ALT.replace("HZTG", "HZTG2"), "https://github.com/HZTG/../fremd/game.pck", "https://github.com/HZTG/%2e%2e/x", "https://github.com.boese.de/HZTG/x",
			"https://raw.githubusercontent.com@boese.de/HZTG/x", "https://boese.de/https://github.com/HZTG/x", "http://127.0.0.1:80/x", "file:///HZTG/x", ALT + "\nx", ALT + "\n"]:
		if erlaubt(u):
			f.append("ablage: fremde Adresse erlaubt: " + u)
	zettel = "user://update_ort_probe.txt"
	var weg := func(): if FileAccess.file_exists(zettel): DirAccess.remove_absolute(ProjectSettings.globalize_path(zettel))
	weg.call()
	if adressen() != [ALT, KUENFTIG]:
		f.append("ablage: Reihenfolge falsch: %s" % [adressen()])
	var tcp := TCPServer.new()
	if tcp.listen(0, "127.0.0.1") != OK:
		zettel = merk[0]
		probe = merk[1]
		return f + ["ablage: kein Test-Server"]
	var haus := PROBE_HAUS + "%d/" % tcp.get_local_port()
	var seiten := {}
	var takt := Timer.new()
	takt.wait_time = 0.02
	takt.autostart = true
	takt.process_mode = Node.PROCESS_MODE_ALWAYS
	takt.timeout.connect(_bedienen.bind(tcp, seiten, []))
	main.add_child(takt)
	var blatt := func(v: int, neu := "", pck := haus + "gut.pck") -> PackedByteArray:
		return JSON.stringify({"version": v, "pck": pck, "neu": neu}).to_utf8_buffer()
	probe = haus + "alt " + haus + "fest"
	var faelle := [   # Name, was wo liegt, erwartete Fassung, erwarteter Zettel danach
		["alles weg", {}, 0, ""],
		["alte Adresse antwortet", {"alt": blatt.call(5), "fest": blatt.call(9)}, 5, ""],
		["Rückfall auf den festen Ort", {"fest": blatt.call(9)}, 9, ""],
		["Müll statt Antwort", {"alt": "<html>Bitte anmelden</html>".to_utf8_buffer(), "fest": blatt.call(9)}, 9, ""],
		["Datei liegt woanders", {"alt": blatt.call(12, "", "https://boese.de/game.pck"), "fest": blatt.call(9)}, 9, ""],
		["fremder neuer Ort", {"alt": blatt.call(5, "https://boese.de/version.json")}, 5, ""],
		["neuer Ort noch leer", {"alt": blatt.call(5, haus + "neu")}, 5, haus + "neu"],
		["alt zeigt auf neu", {"alt": blatt.call(5, haus + "neu"), "neu": blatt.call(7)}, 7, haus + "neu"],
		["alt weg, Zettel gilt", {"neu": blatt.call(8), "fest": blatt.call(9)}, 8, haus + "neu"],
	]
	for fall in faelle:
		seiten.clear()
		seiten.merge(fall[1])
		var da: Dictionary = await suchen(main)
		var ort := FileAccess.get_file_as_string(zettel) if FileAccess.file_exists(zettel) else ""
		if da.get("version", 0) != fall[2] or ort != fall[3]:
			f.append("ablage: %s: Fassung %s, Zettel \"%s\"" % [fall[0], da.get("version", 0), ort])
	await _ladetest(main, haus, seiten, blatt, f)
	weg.call()
	takt.queue_free()
	tcp.stop()
	zettel = merk[0]
	probe = merk[1]
	main.update_neu = merk[2]
	main.update_url = merk[3]
	main.update_liegt = merk[4]
	return f


## Der ganze Weg über den neuen Ort: finden, laden, prüfen. Eine beschädigte Datei darf nicht liegen bleiben.
static func _ladetest(main: Node, haus: String, seiten: Dictionary, blatt: Callable, f: Array) -> void:
	if main.PROBE.ist() or main.PLATTFORM.steam() or FileAccess.file_exists("user://update.tmp") or FileAccess.file_exists("user://update_pending.txt"):
		return
	var p := "user://ablage_probe.pck"
	var packer := PCKPacker.new()
	packer.pck_start(p)
	packer.add_file("res://probe.gd", "res://ablage.gd" if FileAccess.file_exists("res://ablage.gd") else "res://project.binary")
	packer.flush()
	packer = null
	var gut := FileAccess.get_file_as_bytes(p)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var kaputt := gut.duplicate()
	kaputt[gut.size() - 200] ^= 1
	seiten.clear()
	seiten["fest"] = blatt.call(9999)
	main.update_neu = 0
	await main._check_update(false)
	if main.update_neu != 9999:
		f.append("ablage: _check_update findet den neuen Ort nicht")
		return
	for x in [[kaputt, false], [gut, true]]:
		seiten["gut.pck"] = x[0]
		if await main._update_holen(9999) != x[1]:
			f.append("ablage: %s Datei falsch behandelt" % ("gute" if x[1] else "kaputte"))
		for rest in ["user://update.tmp", "user://update_pending.txt"]:
			if FileAccess.file_exists(rest) != x[1]:
				f.append("ablage: %s nach dem Laden falsch" % rest)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(rest))


static func _bedienen(tcp: TCPServer, seiten: Dictionary, gaeste: Array) -> void:
	while tcp.is_connection_available():
		gaeste.append(tcp.take_connection())
	for g: StreamPeerTCP in gaeste.duplicate():
		g.poll()
		if g.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			gaeste.erase(g)
		elif g.get_available_bytes() > 0:
			var was := g.get_utf8_string(g.get_available_bytes()).get_slice(" ", 1).get_slice("?", 0).trim_prefix("/")
			var inhalt: PackedByteArray = seiten.get(was, PackedByteArray())
			g.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % ["200 OK" if was in seiten else "404 Not Found", inhalt.size()]).to_utf8_buffer() + inhalt)
