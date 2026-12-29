extends "res://spaet_zweit.gd"
## Prüfung zu zweit (Runde 215): --host --port=7000 --campfestzwei startet selbst ein zweites Spiel. Der Gast stellt ein Schmuckstück auf,
## wirft Wasserbomben, klopft an Halloween an die Türen und macht den Laternenumzug. Der Host prüft alles nach (CAMPFESTZWEI ...).

const LP := preload("res://lagerplan.gd")
const PLATZ := "SchmuckWohnen"


func _ready() -> void:
	name = "CampfestZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("CAMPFESTZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	await _warte(4.0)
	fk = main.funktionen
	main.baustellen.alle = true  # alle Häuser stehen, sonst gibt es keine Türen
	if multiplayer.is_server():
		await _host()
		print("CAMPFESTZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		multiplayer.server_disconnected.connect(get_tree().quit)
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


@rpc("authority", "call_local", "reliable")
func fest(k: String) -> void:
	main.set_meta("fest_test", k)


func _host() -> void:
	main.unlocked_zone = 14
	main.prog["schmuck_da"] = []
	main.sync_prog.rpc(main.prog)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--campfestzwei"])
	await _bis("Gast ist da", func(): return not multiplayer.get_peers().is_empty(), 240.0)
	if not fehler.is_empty():
		return
	await _bis("Gast hat das Klo aufgestellt", func(): return fk.schmuckplatz.plaetze().get(PLATZ) == "klo", 90.0)
	for k in ["sommerfest", "halloween", "laternenfest"]:
		fest.rpc(k)
		await _warte(2.5)
		weiter.rpc(k, LP.MITTE + Vector3(0, 0.3, 8))
		var ding: String = {"sommerfest": "hai", "halloween": "kuerbis", "laternenfest": "mond"}[k]
		await _bis("Gast verdient %s" % ding, func(): return fk.schmuckplatz.hat(ding), 90.0)
	await _bis("Gast ist fertig", func(): return has_meta("fertig"), 60.0)


func _gast() -> void:
	var ich = main.local_player
	var s: Node = fk.schmuckplatz
	await _bis("Gast hat das Klo", func(): return s.hat("klo"))
	ich.global_position = LP.MITTE + Vector3(0, 0.3, 8)
	await _warte(1.0)
	s.req_stell.rpc_id(1, PLATZ, "klo")
	await _warte(1.0)
	_pruef(not s.plaetze().has(PLATZ), "von weitem geht es nicht")
	ich.global_position = s.ort(PLATZ) + Vector3(0, 0.3, 2)
	await _warte(1.0)
	s.req_stell.rpc_id(1, PLATZ, "mond")
	s.req_stell.rpc_id(1, PLATZ, "klo")
	await _bis("Gast sieht das Klo", func(): return s.plaetze().get(PLATZ) == "klo")

	await _bis("Sommerfest", func(): return schritt == "sommerfest", 60.0)
	var w: Node = fk.campwurf
	await _bis("Haufen und Ziele stehen", func(): return w.haufen.size() == 2 and w.ziele.size() > 1)
	var mehr := 0
	for i in 6:
		ich.global_position = w.haufen[0][0] + Vector3(0, 0.3, 0)
		await _warte(0.6)
		w.req_nehmen.rpc_id(1)
		await _bis("acht Bomben", func(): return w.meine == 8, 4.0)
		var o: Vector3 = w.ziele[0].o
		var zu: Vector3 = (LP.MITTE - o).normalized()
		ich.global_position = o + zu * 4.0 + Vector3(0, 0.3, 0)
		await _warte(0.6)
		for j in 8:
			w.req_wurf.rpc_id(1, atan2(zu.x, zu.z), 0.0, true)
			w.meine -= 1
			await _warte(0.45)
			mehr = maxi(mehr, w.treffer)
		if s.hat("hai"):
			break
	_pruef(mehr >= w.SOLL, "Gast zählt %d Treffer" % mehr)

	await _bis("Halloween", func(): return schritt == "halloween", 60.0)
	var d: Node = fk.dorffest
	await _bis("Türen mit Kürbis", func(): return d.fest == "halloween" and not d.tueren.is_empty())
	for i in d.tuer_soll():
		ich.global_position = d.tueren[i][1] + Vector3(0, 0.3, 0)
		await _warte(0.7)
		d.req_klopf.rpc_id(1, d.tueren[i][0])
	await _bis("Gast hat Karlheinz", func(): return s.hat("kuerbis"))

	await _bis("Laternenfest", func(): return schritt == "laternenfest", 60.0)
	await _bis("Lampions hängen", func(): return d.fest == "laternenfest" and d.lampen.size() > d.LAMPION_SOLL)
	for i in d.lampen.size():
		ich.global_position = (d.lampen[i] as Transform3D).origin + Vector3(0, 0.3, 0.8)
		await _warte(0.6)
		if d.fertig:
			break
	_pruef(d.fertig and d.licht.size() >= d.LAMPION_SOLL, "Gast hat %d Lampions an" % d.licht.size())
	await _bis("Gast hat Luna", func(): return s.hat("mond"))
