extends Node
## Prüfung zu zweit: --host --port=7000 --moebelzwei startet selbst ein zweites Spiel, das beitritt.
## Der Gast stellt seinen einzigen Stuhl auf (doppelt gedrückt), beide sehen ihn, dann packt er ihn wieder ein (MOEBELZWEI ...).

var main: Node
var fehler := []


func _ready() -> void:
	name = "MoebelZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("MOEBELZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	if multiplayer.is_server():
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--moebelzwei"])
		await _host()
		print("MOEBELZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _stuehle() -> int:
	return main.pieces.values().filter(func(p): return p.get("ding", "") == "stuhl").size()


func _host() -> void:
	var t := 0.0
	while multiplayer.get_peers().is_empty() and t < 200.0:
		await _warte(0.5)
		t += 0.5
	if multiplayer.get_peers().is_empty():
		_pruef(false, "kein Gast")
		return
	await _warte(3.0)
	var gast: int = multiplayer.get_peers()[0]
	var holz: int = main.wood_store
	# Update 195: das Fass vom Gastgeber kann der Gast nicht einpacken
	var fass: int = main.next_piece
	main.add_piece.rpc(fass, main.funktionen.aufstellen.typ("fass"), Vector3(-12.5, 0, 239), 0.0, "fass", "Lena")  # beide Spiele heißen hier gleich, darum ein anderer Name
	main._give(gast, "stuhl", 1)
	var stand := false
	while not has_meta("fertig") and t < 300.0:
		await _warte(0.1)
		t += 0.1
		stand = stand or _stuehle() == 1
	_pruef(has_meta("fertig") and stand, "Stuhl vom Gast stand auch beim Host")
	_pruef(main.pieces.has(fass) and int(main.inv[gast].get("fass", 0)) == 0, "Fass vom Gastgeber steht noch")
	_pruef(_stuehle() == 0 and int(main.inv[gast].get("stuhl", 0)) == 1 and main.wood_store == holz, "am Ende wieder im Rucksack, Holz gleich")


func _gast() -> void:
	var a: Node = main.funktionen.aufstellen
	for i in 120:
		if int(main.my_inv.get("stuhl", 0)) == 1:
			break
		await _warte(0.5)
	_pruef(int(main.my_inv.get("stuhl", 0)) == 1, "Stuhl im Rucksack")
	var platz := Vector3(-16, 0, 239)
	main.local_player.global_position = platz + Vector3(0, 0.5, 5)
	await _warte(4.0)
	a.los("stuhl")
	_pruef(main.build_mode and main._avail_pieces() == [a.typ("stuhl")], "nur der Stuhl steht zur Wahl")
	a.req_aufstellen.rpc_id(1, "stuhl", main.LP.ort("schmiede"), 0.0)
	a.req_aufstellen.rpc_id(1, "stuhl", platz, 0.0)
	a.req_aufstellen.rpc_id(1, "stuhl", platz + Vector3(2, 0, 0), 0.0)
	await _warte(3.0)
	_pruef(_stuehle() == 1 and int(main.my_inv.get("stuhl", 0)) == 0, "ein Stuhl steht, keiner mehr im Rucksack")
	_pruef(not main.build_mode, "Aufstellen ist von allein fertig")
	for id in main.pieces.keys():
		if main.pieces[id].get("ding", "") in ["stuhl", "fass"]:
			main.req_remove_piece.rpc_id(1, id)
			main.req_remove_piece.rpc_id(1, id)
	await _warte(3.0)
	_pruef(_stuehle() == 0 and int(main.my_inv.get("stuhl", 0)) == 1, "eingepackt, genau ein Stuhl im Rucksack")
