extends "res://sonder_zweit.gd"
## Runde 215: Hochzeit und Detektiv Dackel zu dritt: --host --port=7000 --ehezwei startet Ada und Ben (EHEZWEI ...).
## Ben sagt erst Nein und dann Ja, der Host ist Hochzeitsgast. Danach lösen die zwei einen Fall zusammen.


func _init() -> void:
	lauf = "ehezwei"


func _host() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	var hz: Node = fk.hochzeit
	var dk: Node = fk.dackel
	var weg := str(main.get_path_to(hz))
	var weg_d := str(main.get_path_to(dk))
	main.unlocked_zone = 5
	main.day_time = 0.4
	main._send_team(0, "")
	_starten("ada", "Ada", 1)
	_starten("ben", "Ben", 2)
	await _bis("Ada und Ben sind da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0 and pid.size() == 2, 240.0)
	if pid.size() < 2:
		return
	await _bis("Traubogen und Detektei stehen", func(): return hz.node.visible and dk.node.visible, 60.0)
	await _warte(6.0)
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	var vorn: Vector3 = hz.node.global_transform * Vector3(0.4, 0.3, -1.2)
	for g in [ada, ben]:
		var o = await _sieht(g, "[fk.hochzeit.node.global_position, fk.dackel.node.global_position]")
		_pruef(o is Array and o[0].distance_to(hz.node.global_position) < 0.1 and o[1].distance_to(dk.node.global_position) < 0.1, "%s sieht beide Orte an derselben Stelle: %s" % [main._pname(g), o])
	await _tu([ben], weg, "req_torte", [], vorn)
	await _tu([ada], weg, "req_antrag", [ben], vorn)
	_pruef(hz.antraege.get(ben, 0) == ada and str(await _sieht(ben, "main.frage.fragen")).contains("hochzeit"), "Ben bekommt die Frage")
	await _sieht(ben, "main.frage.antworten(false)")
	await _warte(1.0)
	_pruef(hz.antraege.is_empty() and hz.verlobt.is_empty() and not hz.laeuft(), "ein Nein ist ein Nein, nichts beginnt")
	hz.herz_ms.clear()
	await _tu([ada], weg, "req_antrag", [ben], vorn)
	await _sieht(ben, "main.frage.antworten(true)")
	await _bis("nach dem Ja beginnt die Hochzeit", func(): return hz.laeuft(), 15.0)
	await _bis("Ada wird gefragt", func(): return hz.schritt() == "ja_a", 60.0)
	await _tu([ben], weg, "req_ja")
	_pruef(hz.schritt() == "ja_a", "Ben kann nicht für Ada antworten")
	await _tu([ada], weg, "req_ja")
	await _bis("Ben wird gefragt", func(): return hz.schritt() == "ja_b", 20.0)
	await _tu([ben], weg, "req_ja")
	await _bis("beide sind verheiratet", func(): return hz.partner("Ada") == "Ben" and hz.partner("Ben") == "Ada", 60.0)
	await _bis("das Fest ist zu Ende", func(): return not hz.laeuft(), 90.0)
	_pruef(await _sieht(ben, "fk.hochzeit.partner(\"Ben\")") == "Ada" and await _sieht(ben, "fk.hochzeit.laeuft()") == false, "auch bei Ben steht es so")
	await _tu([ada], weg, "req_antrag", [1], vorn)
	_pruef(hz.antraege.is_empty(), "wer verheiratet ist, macht keinen zweiten Antrag")
	await _warte(6.0)
	_pruef(main.buffs.get(ada, {}).has("ehe") and main.buffs.get(ben, {}).has("ehe") and not main.buffs.get(1, {}).has("ehe"), "nah beieinander laufen nur die beiden schneller")
	# Der Fall von heute
	main.prog.erase("dackel")
	var geld: float = main.money
	await _tu([ada], weg_d, "req_spur", [0], dk.spur_ort_merk(0))
	await _tu([ben], weg_d, "req_spur", [1], dk.spur_ort_merk(1))
	_pruef(int(dk.stand_().sp) == 3 and int(await _sieht(ada, "fk.dackel.stand_().sp")) == 3, "jeder findet eine Spur, sie zählen zusammen")
	var f: Dictionary = dk.heute()
	_pruef(str(await _sieht(ben, "fk.dackel.heute().leute")) == str(f.leute), "alle haben denselben Fall")
	var wer: int = 4 if int(f.wer) < 0 else int(f.wer)
	var hin: Vector3 = dk.node.global_transform * Vector3(0, 0.3, -3.0)
	await _tu([ben], weg_d, "req_anklage", [(wer + 1) % 4], hin)
	_pruef(int(dk.stand_().gel) == 0 and int(dk.stand_().raus) != 0, "der Falsche ist beleidigt, der Fall bleibt offen")
	await _tu([ada, ben], weg_d, "req_anklage", [wer], hin)
	_pruef(int(dk.stand_().gel) == 1 and int(dk.stand_().n) == 1 and main.money > geld, "zwei klagen zugleich an, belohnt wird einmal")
	await _tu([ada], weg, "req_trennen", [], vorn)
	_pruef(hz.partner("Ben") == "" and await _sieht(ben, "fk.hochzeit.partner(\"Ben\")") == "", "freundliche Trennung kommt bei beiden an")
	OS.kill(pid[ada])
	OS.kill(pid[ben])
