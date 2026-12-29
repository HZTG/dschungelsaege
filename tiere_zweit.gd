extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 215: --host --port=7000 --tiere215zwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Name und Aufnahme gehen vom Gast zum Host und zurück, Tante Emma und der Wummbo laufen bei beiden gleich, Einkaufen nur im Mitlaufen.

const F := preload("res://tierfilter.gd")
var emma_neben := false
var tid := ""   # dieses Tier lernt sprechen (ohne Bild gibt es nicht alle)


func _ready() -> void:
	name = "TiereZweit"
	_lauf.call_deferred()


func _stand() -> Dictionary:
	var ts: Node = fk.tierstimme
	return {"name": main.prog.get("tiername", {}), "ton": main.prog.get("tierton", {}), "da": main.prog.get("tierton", {}).get(tid, []).map(func(x): return ts._da(x[0])),
		"emma": [fk.emma.s, fk.emma.pfad.size(), main.prog.get("emma", {})], "wummbo": [fk.wummbo.s, fk.wummbo.pfad.size()], "schal": fk.fern_schlange.x("k")}


func _process(_d: float) -> void:
	if fk and emma_neben and fk.emma.da():   # der Gast läuft neben ihr her
		var x: Transform3D = fk.emma.hier_x()
		main.local_player.global_position = x * Vector3(2.8, 0.3, 0.0)


func _klang(hoch: float) -> PackedByteArray:
	var w := PackedFloat32Array()
	for i in 22050:
		w.append(0.4 * sin(i * TAU * hoch / 11025.0) * (0.6 + 0.4 * sin(i * 0.002)))
	return F.packen(w)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	var ts: Node = fk.tierstimme
	if not multiplayer.is_server():
		await _gast()
		gast_fertig.rpc_id(1, fehler)
		await _warte(1.0)
		get_tree().quit()
		return
	main.unlocked_zone = 9
	main.sync_prog.rpc(main.prog)
	main.money = 1e6
	# der Host hat schon etwas vorgesprochen, bevor der Gast kommt
	print("TIERZWEI Host sieht ", ts.sammeln().map(func(e): return e.id))
	tid = str(ts.alle.filter(func(e): return not e.id.begins_with("b_"))[0].id)
	main.local_player.global_position = ts.eintrag(tid).n.global_position + Vector3(1.5, 0.3, 0)
	var b := _klang(220.0)
	ts._schreiben(ts.kennwort(b), b)
	await ts._schicken(tid, ts.kennwort(b), b)
	_pruef(ts.toene(tid).size() == 1, "Host hat vorgesprochen")
	_pruef(await _bis(func(): return fk.emma.da() and fk.wummbo.da(), 200.0), "Emma und Wummbo haben einen Weg")
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--tiere215zwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	await _bis(func(): return has_meta("fertig"), 300.0)
	_pruef(has_meta("fertig"), "Gast ist fertig geworden")
	print("TIERE215 ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(1.0)
	get_tree().quit()


func _frisch() -> void:
	host_stand = {}
	frage.rpc_id(1)
	await _bis(func(): return not host_stand.is_empty(), 5.0)


func _gast() -> void:
	var ts: Node = fk.tierstimme
	tid = str(main.prog.get("tierton", {"": 0}).keys()[0])
	ts.sammeln()
	_pruef(not ts.eintrag(tid).is_empty(), "Gast hat das Tier %s" % tid)
	if not ts.eintrag(tid).is_empty():
		main.local_player.global_position = ts.eintrag(tid).n.global_position + Vector3(-1.5, 0.3, 0)
	await _warte(1.5)
	var da: Array = ts.toene(tid)
	_pruef(da.size() == 1, "Gast kennt den Satz vom Host")
	ts._suchen()   # ohne Bild sucht es nicht von allein
	_pruef(da.size() == 1 and await _bis(func(): return ts._da(da[0][0]), 20.0), "und hat die Aufnahme geholt")
	ts.req_name.rpc_id(1, tid, "Rudi Rad")
	_pruef(await _bis(func(): return main.prog.get("tiername", {}).get(tid, "") == "Rudi Rad", 5.0), "der Name kommt überall an")
	ts.req_name.rpc_id(1, "gibtsnicht", "Quatsch")
	var b := _klang(330.0)
	ts._schreiben(ts.kennwort(b), b)
	await ts._schicken(tid, ts.kennwort(b), b)
	await _warte(1.5)
	# zu groß und falsches Kennwort: nimmt der Host nicht an
	ts.req_ton.rpc_id(1, tid, ts.kennwort(PackedByteArray([1])), 400)
	ts.req_stueck.rpc_id(1, ts.kennwort(PackedByteArray([1])), b.slice(0, 400))
	ts.req_ton.rpc_id(1, tid, ts.kennwort(b), 9999999)
	await _warte(1.0)
	await _frisch()
	_pruef(host_stand.get("da", []) == [true, true] and not host_stand.name.has("gibtsnicht"), "Host hat genau beide Aufnahmen: %s" % [host_stand.get("da")])
	_pruef(await _bis(func(): return fk.emma.da() and fk.wummbo.da(), 20.0), "Gast kennt die Wege")
	await _warte(3.0)
	await _frisch()
	_pruef(absf(host_stand.emma[0] - fk.emma.s) < 2.0 and host_stand.emma[1] == fk.emma.pfad.size(), "Emma läuft gleich: %.1f und %.1f m" % [host_stand.emma[0], fk.emma.s])
	_pruef(absf(host_stand.wummbo[0] - fk.wummbo.s) < 2.0, "Wummbo läuft gleich: %.1f und %.1f m" % [host_stand.wummbo[0], fk.wummbo.s])
	var ich: String = main._pname(main._my_id())
	emma_neben = true
	_pruef(await _bis(func(): return not fk.emma.steht and fk.emma.pause <= 0.0, 60.0), "Emma läuft")
	await _warte(2.5)
	fk.emma.req_kauf.rpc_id(1, 0)
	_pruef(await _bis(func(): return int(main.prog.get("emma", {}).get(ich, 0)) == 1, 5.0), "im Mitlaufen eingekauft")
	emma_neben = false
	await _warte(2.0)
	fk.emma.req_kauf.rpc_id(1, 0)
	await _warte(1.5)
	_pruef(int(main.prog.get("emma", {}).get(ich, 0)) == 1, "im Stehen gibt es nichts")
	var k: Node = fk.fern_schlange
	_pruef(await _bis(func(): return k.node and k.node.visible, 20.0), "Kordula liegt da")
	main.local_player.global_position = k.wo(Vector3(0, 0.3, -3.2))
	await _warte(1.5)
	k.will()
	_pruef(await _bis(func(): return k.x("k") == 1, 5.0), "Kuscheln strickt einen Ring")
