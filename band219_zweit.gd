extends Node
## Runde 219, zu zweit: --host --port=7219 --rockzwei. Ein Gast kommt dazu, gibt der Band einen Namen, malt sich an, unterschreibt beim Manager, bezahlt eine Stufe der
## größeren Bühne, spielt mit, springt ins Publikum, erfüllt einen Zettel, gewinnt das Duell und bekommt eine Zugabe. Danach müssen beide dasselbe sehen (ROCKZWEI ...).

const KEYS := ["bandname", "bandgesicht", "bandvertrag", "bandgross", "bandsprung", "bandduell", "bandzettel", "bandzugabe"]

var main: Node
var fk: Node
var gast := false
var fehler := []
var fertig := false


func _ready() -> void:
	name = "RockZwei"
	gast = "--join=127.0.0.1" in OS.get_cmdline_user_args()
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("ROCKZWEI %s %s %s" % ["Gast" if gast else "Host", "ok   " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _bis(was: String, f: Callable, sek: float) -> bool:
	var t := 0.0
	while t < sek and not f.call():
		await _warte(0.1)
		t += 0.1
	_pruef(f.call(), was)
	return f.call()


func _bild() -> String:
	return JSON.stringify(KEYS.map(func(k): return main.prog.get(k)) + [fk.bandkampf.modus, fk.bandkampf.satz, fk.bandkampf.urteil], "", true)


@rpc("authority", "reliable")
func vergleich(s: String) -> void:
	var ich := _bild()
	_pruef(JSON.parse_string(s) == JSON.parse_string(ich), "gleicher Stand wie der Host")
	if s != ich:
		print("HOST ", s, "\nICH  ", ich)
	_pruef(fk.bandgross.stufe() == 1, "die Stufe steht")
	gast_fertig.rpc_id(1, fehler)


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig = true


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(4.0)
	fk = main.funktionen
	main.cfg["tut"] = main.tutor.FERTIG
	if gast:
		await _gast()
		return
	main.unlocked_zone = 9
	main.money = 1.0e9
	main.prog["riesenei"] = {"da": 1}
	main.prog["bandlieder"] = 9
	main.sync_prog.rpc(main.prog)
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("rockgast"))
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--rockzwei"])
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)
	await _bis("ein Gast ist da", func(): return main.players_node.get_child_count() == 2, 180.0)
	var g: int = 0
	for p in main.players_node.get_children():
		if p.peer_id != 1:
			g = p.peer_id
	var b: Node = fk.bandheld
	await _bis("der Gast hat der Band einen Namen gegeben", func(): return main.prog.get("bandname", "") == "Die Donnerdackel", 60.0)
	await _bis("der Gast ist angemalt", func(): return fk.bandnieten.gesicht(main._pname(g)) == [2, 3, 4], 20.0)
	await _bis("der Gast hat unterschrieben", func(): return fk.bandmanager.gilt() >= 0, 20.0)
	await _bis("der Gast hat acht Balken bezahlt, eine Stufe steht", func(): return fk.bandgross.stufe() == 1 and int(fk.bandgross.daten().w.get(main._pname(g), 0)) == 8, 30.0)
	main.local_player.global_position = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
	await _bis("der Gast steht an der Bahn", func(): return b.wer.has(g), 30.0)
	_pruef(b.platz_geben(1, b.SATZ.RONNY, 1, -1, false), "der Host spielt auch mit")
	await _bis("ein Lied läuft", func(): return main.juke.playing and not main.juke.auto, 10.0)
	await _warte(1.0)
	main.stop_song.rpc()
	await _bis("der Gast will das Duell", func(): return fk.bandduell.an(), 10.0)
	await _bis("der Gast springt ins Publikum", func(): return fk.bandsprung.wer == g, 10.0)
	_pruef(b.fremd(), "so lange fängt kein Lied an")
	await _bis("er steht wieder", func(): return fk.bandsprung.wer == 0, 15.0)
	fk.bandzettel.werfen.rpc([["Habt ihr auch was mit Käse?", 0, -1], ["", 3, 4]])
	await _bis("der Gast erfüllt den Zettel", func(): return main.juke.playing and main.juke.title == b.lieder()[4], 12.0)
	await _bis("der Gast hat die Haare geschüttelt", func(): return absf(fk.bandhaare.mehr(g) - fk.bandhaare.MEHR) < 0.001, 10.0)
	b.ergebnis(1, main.juke.title, b.SATZ.RONNY, 98, 100, 90, 5000, true)
	b.gezaehlt[1] = b.lied_da[1]
	await _bis("das Duell ist gewonnen", func(): return int(fk.bandduell.daten().s) == 1, 10.0)
	_pruef(int(fk.bandzettel.daten().n) == 1 and int(fk.bandmanager.daten().rest) == 2, "Zettel und Vertrag zählen das Lied einmal (%s, %s)" % [fk.bandzettel.daten(), fk.bandmanager.daten()])
	main.stop_song.rpc()
	await _bis("das Publikum will eine Zugabe", func(): return fk.bandzugabe.laeuft(), 15.0)
	await _bis("die Zugabe läuft", func(): return main.juke.playing and fk.bandzugabe.mal() == 2.0, 20.0)
	await _warte(1.0)
	main.stop_song.rpc()
	await _bis("die Zugabe ist gezählt", func(): return int(main.prog.get("bandzugabe", 0)) == 1, 10.0)
	b.weg(1)
	await _warte(2.0)
	vergleich.rpc(_bild())
	await _bis("der Gast ist fertig", func(): return fertig, 30.0)
	print("ROCKZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	if OS.is_process_running(pid):
		OS.kill(pid)
	get_tree().quit()


func _gast() -> void:
	var b: Node = fk.bandheld
	fk.bandname.req_name.rpc_id(1, "  Die Donnerdackel ")
	await _bis("der Name steht auch bei mir", func(): return fk.bandname.titel() == "Die Donnerdackel", 10.0)
	fk.bandnieten.req_gesicht.rpc_id(1, [99, 0, 0])
	fk.bandnieten.req_gesicht.rpc_id(1, [2, 3, 4])
	await _bis("mein Gesicht ist angemalt", func(): return fk.bandnieten.gesicht(fk.ich()) == [2, 3, 4], 10.0)
	fk.bandmanager.req_vertrag.rpc_id(1, fk.bandmanager.angebot())
	await _bis("der Vertrag gilt", func(): return fk.bandmanager.gilt() >= 0, 10.0)
	for i in 8:
		fk.bandgross.req_balken.rpc_id(1)
		await _warte(0.4)
	main.local_player.global_position = main.dorf.spot_pos() + Vector3(0, 0.3, 1.0)
	await _warte(3.0)
	b.req_platz.rpc_id(1, b.SATZ.FRITZ, 0, 2, false)
	await _bis("ich stehe an der Bahn", func(): return b.wer.has(main._my_id()), 10.0)
	await _bis("beide spielen", func(): return b.wer.size() == 2 and main.juke.playing, 15.0)
	await _bis("Pause", func(): return not main.juke.playing, 15.0)
	await _warte(0.5)
	fk.bandkampf.req_modus.rpc_id(1, fk.bandkampf.DUELL)
	await _bis("Duell an", func(): return fk.bandduell.an(), 5.0)
	fk.bandsprung.req_sprung.rpc_id(1)
	await _bis("ich fliege", func(): return fk.bandsprung.wer == main._my_id(), 5.0)
	await _bis("zwei Zettel sind da", func(): return fk.bandzettel.liste.size() == 2, 25.0)
	fk.bandzettel.req_spielen.rpc_id(1)
	await _bis("mein Wunschlied läuft", func(): return main.juke.playing and main.juke.title == b.lieder()[4], 10.0)
	await _warte(0.5)
	fk.bandhaare.req_zahl.rpc_id(1, 99999)
	await _warte(0.5)
	b.req_ergebnis.rpc_id(1, 98, 100, 90, 5000, true)
	b.req_ergebnis.rpc_id(1, 98, 100, 90, 5000, true)
	await _bis("ich sehe die Kellen", func(): return fk.bandkampf.urteil.size() == fk.bandkampf.N, 10.0)
	await _bis("bei mir wird es dunkel", func(): return fk.bandzugabe.laeuft(), 20.0)
	await _bis("die Zugabe läuft auch bei mir", func(): return main.juke.playing and not fk.bandzugabe.laeuft(), 20.0)
	await _warte(90.0)
	get_tree().quit()
