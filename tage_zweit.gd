extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 216: --host --port=7000 --tagezwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Der Gast erlebt die drei verrückten Tage, lässt sich fällen, reist in der Zeit, strickt, sammelt Knochen, kitzelt im Traum, weckt Ottokar,
## heizt das Ei bis Frieda schlüpft und fliegt mit dem Host. Danach muss bei beiden dasselbe im Spielstand stehen.

const FELDER_ := ["knochen", "traum", "riesenei", "sterne", "abenteuer", "sondertag"]


func _ready() -> void:
	name = "TageZweit"
	_lauf.call_deferred()


func _stand() -> Dictionary:
	var d := {"otto": main.prog.get("verb", {}).get("otto", 0), "geld": main.money}
	for k in FELDER_:
		d[k] = main.prog.get(k)
	for a in ["axtbaum", "zeit", "karla"]:
		d[a] = main.prog.get("fern", {}).get(a)
	return d


var durch := false
var halt_ := Vector3.INF   # ohne Bild gibt es im Traum keinen Boden: dort festhalten


func _process(_d: float) -> void:
	if halt_ != Vector3.INF:
		main.local_player.global_position = halt_


@rpc("any_peer", "reliable")
func bitte(was: String) -> void:
	match was:
		"kopf", "stumm", "musical":
			main.prog["sondertag"] = {"tag": main.draussen.klima.tage(), "art": was, "vor": main.draussen.klima.tage()}
			main.sync_prog.rpc(main.prog)
		"nacht":
			fk.riesenei._wachsen()
		"rein":   # der Host steigt auch auf
			_hin(fk.riesenei, Vector3(0, 0, -4))
			fk.riesenei.req.rpc_id(1, "rein", 0)
		"medaille":   # ohne Bild schaut die Tabelle nicht von allein
			fk.abenteuer.schauen()
		"sterne":
			main.prog["denkmal"] = [{"n": "Ada, Bo", "s": 1}]
			main.day_time = 0.9


func _hin(m: Node, l: Vector3) -> void:
	main.local_player.global_position = m.wo(l + Vector3(0, 0.3, 0)) if m.has_method("wo") else m.node.to_global(l + Vector3(0, 0.3, 0))


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	main.draussen.klima.force = "regen"   # auf beiden Rechnern: der Bergsee ist voll
	if not multiplayer.is_server():
		await _gast()
		if not durch:
			fehler.append("der Gast ist mittendrin stehen geblieben")
		gast_fertig.rpc_id(1, fehler)
		await _warte(1.0)
		get_tree().quit()
		return
	main.unlocked_zone = main.MAX_ZONE
	main.prog.get_or_add("spaet", {})["riese"] = 1
	for k in ["knochen", "traum", "riesenei", "sterne", "abenteuer", "denkmal"]:
		main.prog.erase(k)
	main.prog["wn"] = {"t": 99999.0}   # sonst sind die verborgenen Orte noch zu
	main.money = 1e15
	main.sync_prog.rpc(main.prog)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--tagezwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return has_meta("fertig"), 500.0), "Gast ist fertig geworden")
	print("TAGEZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(1.0)
	get_tree().quit()


func _frisch() -> void:
	host_stand = {}
	frage.rpc_id(1)
	await _bis(func(): return not host_stand.is_empty(), 5.0)


func _da(m: Node, l := Vector3(0, 0, -4)) -> bool:
	if m == fk.riesenei:   # wird erst gebaut, wenn jemand kommt
		main.local_player.global_position = m.ort().p + Vector3(0, 0.3, 12)
	if not await _bis(func(): return m.node != null and m.node.visible, 60.0):
		_pruef(false, "%s steht im Wald" % m.name)
		return false
	_hin(m, l)
	await _warte(1.2)   # bis der Host weiß, wo der Gast steht
	return true


func _gast() -> void:
	for a in ["kopf", "stumm", "musical"]:
		bitte.rpc_id(1, a)
		_pruef(await _bis(func(): return str(fk.sondertag.st().get("art", "")) == a, 5.0), "der Tag '%s' kommt beim Gast an" % a)
		await _bis(func(): return "ab_" + a in main.prog.get("abenteuer", []), 1.0)
	var ich: String = main._pname(main._my_id())
	# Knorbert fällt den Gast (der fünfte Trick sitzt)
	var ab: Node = fk.fern_axtbaum
	if await _da(ab, ab.HIER):
		for i in 5:
			_hin(ab, ab.HIER)
			ab.will()
			_pruef(await _bis(func(): return ab.x("n") == i + 1, ab.DAUER + 4.0), "Knorbert Versuch %d" % (i + 1))
			await _warte(ab.DAUER + 0.4)
		_pruef(ab.x("m") == 1, "Knorbert hat den Gast gefällt")
	var ze: Node = fk.fern_zeit
	if await _da(ze):
		ze.req_reise.rpc_id(1, PackedVector2Array([Vector2(INF, 0)]))   # Unfug nimmt der Host nicht
		var p: Vector3 = ze.wo(Vector3(0, 0, -4.0))
		ze.req_reise.rpc_id(1, PackedVector2Array([Vector2(p.x, p.z)]))
		_pruef(await _bis(func(): return ze.doppel.has(main._my_id()) and ze.x("n") == 1, 6.0), "Zeitreise mit Doppelgänger")
		await _warte(1.0)
		ze.req_hand.rpc_id(1, main._my_id())
		_pruef(await _bis(func(): return ze.x("h") == 1, 5.0), "sich selbst die Hand gegeben")
	var ka: Node = fk.fern_karla
	if await _da(ka):
		for i in ka.SCHUB:
			main.local_player.global_position = ka.wo(ka._wolle_ort(ka.x("n"), i)) + Vector3(0, 0.3, 1.0)
			await _warte(0.9)
			ka.will()
			await _warte(0.4)
		_pruef(await _bis(func(): return ka.x("n") == 1, 5.0), "Karla hat einen Streifen gestrickt")
	# alle zwölf Knochen, dann das Gestell
	for z in fk.knochen.ZONEN:
		var l: Dictionary = fk.waldplatz.liste(z, "knochen")
		if l.is_empty():
			_pruef(false, "kein Knochen in Zone %d" % z)
			continue
		var k: Vector2i = l.keys()[0]
		main.local_player.global_position = Vector3(k.x, 0.3, k.y)
		await _warte(1.0)
		fk.knochen.will(k)
		await _bis(func(): return z in fk.knochen.da_zonen(), 3.0)
	_pruef(fk.knochen.da_zonen().size() == 12, "zwölf Knochen gefunden: %s" % [fk.knochen.da_zonen()])
	var sk: Node = fk.fern_skelett
	if await _da(sk):
		for i in 12:
			sk.will()
			await _bis(func(): return sk.eingebaut() == i + 1, 3.0)
			await _warte(0.3)
		_pruef(sk.lebt() and sk.daten().get("f", "") == ich, "Klapperich lebt und folgt dem Gast")
	# im Traum des Riesen
	var tr_: Node = fk.riesentraum
	halt_ = tr_.ort() + tr_.ZEHEN + Vector3(0, 0.5, 3.0)
	await _warte(1.5)
	for i in tr_.KITZEL:
		tr_.req_zeh.rpc_id(1)
		await _warte(0.9)
	_pruef(await _bis(func(): return tr_.st("m") == 1, 4.0), "der Traum ist zu Ende geträumt")
	# Ottokar
	var see: Node = main.draussen.verborgen.dinge[5]
	halt_ = see.welt(see.P(90, 8.2, see.VOLL)) + Vector3(1.5, 0, 0)
	await _warte(1.5)
	for i in 3:
		see.will("boje")
		await _warte(1.2)
	_pruef(await _bis(func(): return int(main.prog.get("verb", {}).get("otto", 0)) == 1, 5.0), "Ottokar ist wach")
	halt_ = Vector3.INF
	# das Ei: neun Nächte, dann schlüpft Frieda
	var ei: Node = fk.riesenei
	if await _da(ei):
		for tag_ in ei.FERTIG:
			for i in ei.OEFEN:
				ei.req.rpc_id(1, "ofen", 0)
				await _bis(func(): return ei.st("o") >= i + 1 or ei.geschluepft(), 3.0)
				await _warte(0.55)
			if tag_ < ei.FERTIG - 1:
				ei.req.rpc_id(1, "ofen", 0)   # ein sechster Ofen kostet nichts
				bitte.rpc_id(1, "nacht")
				await _bis(func(): return ei.st("o") == 0, 3.0)
		_pruef(ei.geschluepft(), "Frieda ist geschlüpft: %s" % [main.prog.get("riesenei")])
		_pruef(int(main.prog.get("riesenei", {}).get("w", {}).get(ich, 0)) == ei.FERTIG * ei.OEFEN, "genau 50 Öfen bezahlt")
		await _warte(ei.SCHAU + 1.0)
		bitte.rpc_id(1, "rein")
		await _warte(0.6)
		_hin(ei, Vector3(1, 0, -4))
		await _warte(0.6)
		ei.req.rpc_id(1, "rein", 1)
		_pruef(await _bis(func(): return ei.gaeste.size() == 2, 5.0), "beide sitzen auf Frieda: %s" % [ei.gaeste])
		ei.req.rpc_id(1, "los", 0)
		_pruef(await _bis(func(): return ei.flug_t >= 0.0 and main.local_player.global_position.y > 12.0, 30.0), "Frieda fliegt mit dem Gast")
		_pruef(await _bis(func(): return ei.flug_t < 0.0, ei.FLUG + 20.0), "und landet wieder")
		_pruef(await _bis(func(): return ei.gaeste.is_empty() and main.local_player.global_position.y < 6.0, 6.0), "alle sind wieder am Boden, Höhe %.1f" % main.local_player.global_position.y)
	bitte.rpc_id(1, "sterne")
	_pruef(await _bis(func(): return int(main.prog.get("sterne", 0)) == 1, 15.0), "die Sternbilder gehen auf")
	for i in 14:
		bitte.rpc_id(1, "medaille")
	await _warte(1.0)
	_pruef(await _bis(func(): return ["ab_knorbert", "ab_zeit", "ab_knochen", "ab_traum", "ab_frieda", "ab_himmel"].all(func(x): return fk.abenteuer.hat(x)), 60.0), "die Medaillen sind da: %s" % [main.prog.get("abenteuer")])
	await _frisch()
	var hier := _stand()
	for k in hier:
		if k != "geld":
			_pruef(JSON.stringify(hier[k]) == JSON.stringify(host_stand.get(k)), "gleicher Stand: %s" % k)
	durch = true
