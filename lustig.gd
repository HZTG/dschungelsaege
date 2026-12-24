extends "res://zielmodul.gd"
## Update 162 Vierzig Quatsch-Erfolge. Jeder hängt als kleine Medaille am Kapitel-Pfahl (kapitel.gd) und zählt als Ruhm.
## Was man selbst tut (springen, stehen, tanzen), merkt der eigene Rechner und meldet es dem Host. Zahlen aus dem Spielstand prüft der Host allein.
## Daten: main.prog.lustig [ids]

## [Kürzel, Titel, was man tun muss]
const LISTE := [
	["huepf", "Flummi", "Springe 100 Mal."],
	["hoch", "Dicke Luft", "Klettere höher als 25 Meter."],
	["still", "Wurzeln geschlagen", "Steh zwei Minuten still."],
	["feuer", "Tanzbär", "Tanze am Lagerfeuer."],
	["nachttanz", "Glühwürmchen", "Tanze nachts mitten im Wald."],
	["gitarre", "Luftnummer", "Spiele Luftgitarre auf einem Dach oder Felsen."],
	["bauch", "Bauchlandung", "Falle mehr als 12 Meter tief."],
	["platt", "Platt wie ein Blatt", "Lass dich von einem Baum plattmachen."],
	["marke", "Briefmarken-Sammlung", "Lass dich zehn Mal plattmachen."],
	["leise", "Schleichkatze", "Schleiche eine Minute lang."],
	["ritt", "Sattelfest", "Reite fünf Minuten auf Kapi."],
	["segel", "Flugschein", "Bleib 15 Sekunden lang in der Luft."],
	["dusche", "Frisch geduscht", "Steh drei Minuten im Regen."],
	["gefuehle", "Große Gefühle", "Benutze acht verschiedene Gesten."],
	["fenster", "Fensterputzer", "Öffne 40 Fenster an einem Tag."],
	["verlaufen", "Wo bin ich?", "Schau zehn Mal auf die Karte."],
	["theater", "Affentheater", "Steh ganz nah bei drei Affen."],
	["packesel", "Packesel", "Lauf drei Minuten mit vollem Rucksack herum."],
	["leer", "Pleitegeier", "Habt weniger als 10 Geld, obwohl Zone 3 offen ist."],
	["schnaps", "Schnapszahl", "Euer Geld besteht nur aus einer Ziffer, zum Beispiel 7777."],
	["sitz", "Sitzfleisch", "Spiele zwei Stunden am Stück."],
	["nachteule", "Geh ins Bett!", "Spiele zwischen Mitternacht und vier Uhr."],
	["frueh", "Früher Vogel", "Spiele zwischen fünf und sieben Uhr morgens."],
	["stiefel", "Schuhladen", "Trage drei alte Stiefel im Rucksack."],
	["enten", "Entenfamilie", "Trage drei Gummi-Enten im Rucksack."],
	["bananen", "Bananen-Republik", "Trage 30 Bananen im Rucksack."],
	["obst", "Obstsalat", "Hab Kokosnuss, Melone und Banane dabei."],
	["knall", "Bitte nicht rauchen", "Trage fünf Riesen-Raketen im Rucksack."],
	["rausch", "Volles Programm", "Hab vier Effekte auf einmal."],
	["hut1", "Oben ohne", "Ein Affe klaut dir die Mütze."],
	["hut10", "Hutspender", "Affen klauen euch zehn Mützen."],
	["selfie", "Ich und ich", "Mach ein Selfie."],
	["affenfoto", "Bitte lächeln", "Mach ein Foto von einem Affen."],
	["paparazzi", "Paparazzi", "Klebt zwölf Fotos ins Album."],
	["marathon", "Marathon", "Lauft zusammen 42.195 Meter."],
	["rempler", "Rempler", "Schubst euch zehn Mal."],
	["schenker", "Weihnachtsmann", "Macht fünf Geschenke."],
	["sorge", "Alles muss raus", "Verkaufe 20 Sachen auf einmal."],
	["antwort", "Die Antwort auf alles", "Erreicht Level 42."],
	["wankel", "Wankelmut", "Baut eine Camp-Entscheidung wieder um."]]
const TAKT := 0.5

var acc := 0.0
var zahl := {}              # id -> gezählt (nur in dieser Sitzung)
var gemeldet := {}
var steht := Vector3.INF
var boden_y := 0.0          # höchster Punkt im Sprung
var in_luft := false
var platt := false
var fenster := ""
var gesten := {}
var start := 0


func hat(id: String) -> bool:
	return id in main.prog.get("lustig", [])


## Host: geschafft. Kleines Geld, Medaille, ein Bild davon.
func geben(id: String, wer: String) -> void:
	if not host() or hat(id):
		return
	for e in LISTE:
		if e[0] == id:
			var l: Array = main.prog.get("lustig", [])
			l.append(id)
			main.prog["lustig"] = l
			var g: float = main.zone_value(main.unlocked_zone) * 6.0 * main.mill_mult()
			print("MP lustig.gd:76 ", main.money)
			main.money += g
			main._send_team(0, "QUATSCH-MEDAILLE: %s! (%s)  +%s Geld" % [e[1], wer, main.fmt(g)])
			fk.momente.merken(str(e[1]), 0.3)
			return


@rpc("any_peer", "call_local", "reliable")
func req_lustig(id: String) -> void:
	if multiplayer.is_server():
		geben(id, main._pname(main._sender()))


func _melde(id: String) -> void:
	if hat(id) or gemeldet.has(id):
		return
	gemeldet[id] = true
	req_lustig.rpc_id(1, id)


func _mehr(id: String, um: float, ziel: float) -> void:
	zahl[id] = float(zahl.get(id, 0.0)) + um
	if zahl[id] >= ziel:
		_melde(id)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or headless:
		return
	var lp = main.local_player
	_luft(lp, delta)
	var pl: bool = lp.squash_t > 0.0
	if pl and not platt:
		_melde("platt")
		_mehr("marke", 1, 10)
	platt = pl
	acc += delta
	if acc < TAKT:
		return
	acc = 0.0
	if start == 0:
		start = Time.get_ticks_msec()
	if main.tutor and not main.tutor.fertig():
		return
	_ich(lp)
	if multiplayer.is_server():
		_host()


## Springen, Fallen, Schweben: braucht jedes Bild
func _luft(lp: Node, delta: float) -> void:
	var y: float = lp.global_position.y
	if lp.is_on_floor():
		if in_luft and boden_y - y > 12.0 and boden_y - y < 200.0 and not lp.gliding:
			_melde("bauch")
		in_luft = false
		zahl["segel"] = 0.0
		return
	if not in_luft:
		in_luft = true
		boden_y = y
		if lp.velocity.y > 2.0:
			_mehr("huepf", 1, 100)
	boden_y = maxf(boden_y, y) if not lp.gliding else y
	if lp.gliding:
		_mehr("segel", delta, 15.0)


func _ich(lp: Node) -> void:
	var p: Vector3 = lp.global_position
	var frei: bool = main.overlay_kind == "" and not main.build_mode
	if p.y > 25.0:
		_melde("hoch")
	if frei and steht.distance_to(p) < 0.15 and not lp.chopping:
		_mehr("still", TAKT, 120.0)
	else:
		zahl["still"] = 0.0
	steht = p
	if lp.emote_t > 0.0:
		gesten[lp.emote_kind] = true
		if gesten.size() >= 8:
			_melde("gefuehle")
		if lp.emote_kind in main.DANCES and p.distance_to(main.FIRE_POS) < 9.0:
			_melde("feuer")
		if lp.emote_kind in main.DANCES and main.is_night() and main._dist_c(p) > main.ZR[0] + 10.0:
			_melde("nachttanz")
		if lp.emote_kind == "gitarre" and p.y > 3.0:
			_melde("gitarre")
	if lp.schleicht:
		_mehr("leise", TAKT, 60.0)
	if lp.riding:
		_mehr("ritt", TAKT, 300.0)
	if main.draussen.klima.regnet():
		_mehr("dusche", TAKT, 180.0)
	if int(main.carry.get(main._my_id(), 0)) >= main.bag_cap() and lp.velocity.length() > 1.0:
		_mehr("packesel", TAKT, 180.0)
	if main.overlay_kind != fenster:
		fenster = main.overlay_kind
		if fenster != "":
			_mehr("fenster", 1, 40)
		if fenster == "weltkarte":
			_mehr("verlaufen", 1, 10)
	var nah := 0
	for m in main.monkeys:
		nah += int(m.pos.distance_squared_to(p) < 16.0)
	if nah >= 3:
		_melde("theater")
	if Time.get_ticks_msec() - start > 7200000:
		_melde("sitz")
	var h: int = Time.get_time_dict_from_system().hour
	if h < 4:
		_melde("nachteule")
	elif h == 5 or h == 6:
		_melde("frueh")
	var inv: Dictionary = main.my_inv
	for e in [["stiefel", "stiefel", 3], ["enten", "ente", 3], ["bananen", "banane", 30], ["knall", "feuerwerk", 5]]:
		if int(inv.get(e[1], 0)) >= e[2]:
			_melde(e[0])
	if ["kokos", "melone", "banane"].all(func(k): return int(inv.get(k, 0)) > 0):
		_melde("obst")
	if main.my_buffs.keys().filter(func(b): return main.has_buff(b)).size() >= 4:
		_melde("rausch")


## Alles, was der Host aus seinen Zahlen sieht. Höchstens eine Medaille je Durchgang.
func _host() -> void:
	for id in pruefen():
		if not hat(id):
			geben(id, "Team")
			return


func pruefen() -> Array:
	var s := {}
	for n in main.stats:
		for k in ["hutklau", "laufen", "schubser", "geschenke"]:
			s[k] = float(s.get(k, 0.0)) + float(main.stats[n].get(k, 0.0))
	var album: Array = fk.fotos.album()
	var geld := str(int(clampf(main.money, 0.0, 9.0e15)))
	var ok := {"hut1": s.get("hutklau", 0.0) >= 1.0, "hut10": s.get("hutklau", 0.0) >= 10.0, "marathon": s.get("laufen", 0.0) >= 42195.0, "rempler": s.get("schubser", 0.0) >= 10.0,
		"schenker": s.get("geschenke", 0.0) >= 5.0, "paparazzi": album.size() >= 12, "selfie": album.any(func(e): return str(e.motiv) == "selfie"), "affenfoto": album.any(func(e): return str(e.motiv) == "affe"),
		"leer": main.unlocked_zone >= 3 and main.money < 10.0, "schnaps": geld.length() >= 3 and geld.count(geld[0]) == geld.length(), "antwort": int(main.prog.get("lvl", 0)) >= 41,
		"wankel": int(main.prog.get("kap", {}).get("umbau", 0)) > 0}
	return ok.keys().filter(func(k): return ok[k])


func inhalt(ob: Control) -> void:
	var g: Node = main.guistil
	var da: Array = main.prog.get("lustig", [])
	g.leiste(ob, tr("Quatsch-Medaillen  %d / %d" % [da.size(), LISTE.size()]))
	var r: GridContainer = g.raster(ob, 3)
	for nur in [true, false]:
		for e in LISTE:
			if (e[0] in da) == nur:
				var k: PanelContainer = g.kachel(r, "", g.GOLD, ("✓ " if nur else "") + tr(e[1]), e[2], [], "card_max" if nur else "card_off")
				k.custom_minimum_size.x = 270


func selbsttest() -> Array:
	var f := []
	if LISTE.size() != 40:
		f.append("lustig %d Stück" % LISTE.size())
	var ids := {}
	for e in LISTE:
		ids[e[0]] = true
	for k in main.ERFOLGE:
		if ids.has(k[0]):
			f.append("lustig doppelt %s" % k[0])
	var alt: Array = main.prog.get("lustig", []).duplicate()
	var geld: float = main.money
	var mom: Array = fk.momente.liste().duplicate(true)
	main.prog["lustig"] = []
	req_lustig("quatsch_gibts_nicht")
	print("MP lustig.gd:248 ", main.money)
	main.money = 7777.0
	if not "schnaps" in pruefen():
		f.append("lustig schnapszahl")
	print("MP lustig.gd:251 ", main.money)
	main.money = 7778.0
	if "schnaps" in pruefen():
		f.append("lustig keine schnapszahl")
	req_lustig("huepf")
	req_lustig("huepf")
	if ids.size() != 40 or main.prog.lustig != ["huepf"]:
		f.append("lustig %s" % [main.prog.lustig])
	print("MP lustig.gd:258 ", main.money)
	main.money = geld
	main.prog["lustig"] = alt
	main.prog["momente"] = mom
	return f
