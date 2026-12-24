extends RefCounted
## Die EINE Stelle für Steam-Erfolge. Heute gibt es kein Steam-Konto, darum meldet diese Datei noch nichts nach außen.
## Das Spiel vergibt seine Erfolge wie immer (main.ERFOLGE, lustig.LISTE). main._erf_tick ruft abgleichen() alle 3 Sekunden
## auf JEDEM Rechner auf, auch bei Gästen und auch für Erfolge aus alten Spielständen. Jeder Name wird je Spielstart einmal gemeldet.
## Steam anschließen: in melden() die zwei Aufrufe von GodotSteam eintragen, mehr nicht:
##   Steam.setAchievement(api_name(id)); Steam.storeStats()
## Die Liste für Steamworks (API-Name, Name und Text in beiden Sprachen) druckt "--erfolgsliste" beim Selbsttest.

static var gemeldet := {}


## Fassung für Steam (Export-Merkmal "steam", Vorlage "Windows Steam", oder --steam zum Testen): Updates macht nur Steam.
## boot.gd fragt dasselbe selbst, weil es vor dem Update läuft.
static func steam() -> bool:
	return OS.has_feature("steam") or "--steam" in OS.get_cmdline_user_args()


## baum100 -> ERF_BAUM100
static func api_name(id: String) -> String:
	return "ERF_" + id.to_upper()


static func abgleichen(erfolge: Array) -> void:
	for id in erfolge:
		if not gemeldet.has(id):
			gemeldet[id] = true
			melden(str(id))


static func melden(_id: String) -> void:
	pass


## Alle Erfolge, die Steam kennen muss: [Kennung, Name, Text]
static func liste(main: Node) -> Array:
	return main.ERFOLGE + main.funktionen.lustig.LISTE


static func selbsttest(main: Node) -> Array:
	var f := []
	var namen := {}
	var re := RegEx.create_from_string("^[A-Z0-9_]{1,100}$")  # was Steamworks als API-Namen nimmt
	for e in liste(main):
		var n := api_name(e[0])
		if namen.has(n) or re.search(n) == null:
			f.append("plattform-name " + n)
		namen[n] = true
	if namen.size() > 100:  # neue Spiele dürfen auf Steam anfangs höchstens 100 haben
		f.append("plattform: %d Erfolge" % namen.size())
	var alt := gemeldet
	gemeldet = {}
	abgleichen(["baum1", "baum1"])
	if gemeldet.size() != 1:
		f.append("plattform-einmal")
	gemeldet = alt
	if "--erfolgsliste" in OS.get_cmdline_user_args():
		for e in liste(main):
			print("ERFOLG %s | %s | %s" % [api_name(e[0]), e[1], e[2]])
	return f
