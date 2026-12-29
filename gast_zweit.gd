extends "res://sonder_zweit.gd"
## Prüfung zu zweit (Runde 217): --host --port=7000 --gastzwei. Der Gastgeber ist schon in Zone 3, Ada ist ganz neu.
## Lumi führt sie zum Gastgeber, zum ersten gemeinsamen Baum und zum Sägebock. Ihr eigener Fortschritt bleibt dabei stehen.


func _init() -> void:
	lauf = "gastzwei"


## Was Ada gerade tut: [Schritt, Bedingung, Ziel]
const LAGE := "[main.tutor.schritt(), main.tutor.gast, main.tutor.ziel, main.tutor.fertig(), main.tutor.tut_merken(), main.prog.get(\"mieter\", {}).get(main._pname(ich), [0])[0]]"


func _lage(gast_: int) -> Array:
	var l = await _sieht(gast_, LAGE)
	return l if l is Array else [-1, str(l), Vector3.INF, false, -1, -1]


func _bis_schritt(gast_: int, nr: int, was: String, t := 20.0) -> Array:
	var l: Array = await _lage(gast_)
	while l[0] < nr and t > 0.0:
		await _warte(0.5)
		t -= 0.5
		l = await _lage(gast_)
	_pruef(l[0] >= nr, "%s %s" % [was, l])
	return l


func _setz(gast_: int, ort: Vector3) -> void:
	await _sieht(gast_, "main.local_player.set(\"global_position\", %s)" % var_to_str(ort))


func _host() -> void:
	fk = main.funktionen
	main.unlocked_zone = 3
	main.prog["anfang"] = {"da": [main.my_name], "offen": false}
	main.day_time = 0.4
	var baum: int = main.anfang.erster_baum()
	main.local_player.global_position = main.anfang._vor(baum, 2.0) + Vector3(0, 0.3, 0)
	_starten("ada", "Ada", 1)
	await _bis("Ada ist da", func(): return _nr("Ada") != 0 and pid.has(_nr("Ada")), 200.0)
	var ada := _nr("Ada")
	if ada == 0:
		return
	var l: Array = await _lage(ada)
	var t := 15.0
	while l[1] == "" and t > 0.0:
		await _warte(0.5)
		t -= 0.5
		l = await _lage(ada)
	_pruef(l[1] == main.my_name and l[0] == 0 and l[4] == 0, "Lumi begrüßt Ada bei %s: %s" % [main.my_name, l])
	_pruef(l[2] != Vector3.INF and main._flat(l[2]).distance_to(main._flat(main.local_player.global_position)) < 2.0, "das Ziel ist der Gastgeber: %s" % l[2])
	await _setz(ada, main.local_player.global_position + Vector3(2, 0.3, 0))
	l = await _bis_schritt(ada, 1, "Hallo gesagt, jetzt der Baum")
	await _warte(1.0)
	l = await _lage(ada)
	var b: int = main._worker_find_tree(main._flat(l[2])) if l[2] != Vector3.INF else -1
	_pruef(b >= 0 and main.tree_pos(b).distance_to(main._flat(main.local_player.global_position)) < 25.0, "der Baum steht beim Gastgeber")
	main.local_player.global_position = main.tree_pos(b) + Vector3(3, 0.3, 0)
	await _setz(ada, main.tree_pos(b) + Vector3(0, 0.3, 3))
	await _warte(1.0)
	_pruef(main.netzwelt.neulinge.has(ada), "noch kein gemeinsamer Baum")
	main._damage_tree(ada, b, 1.0e9, main.tree_pos(b) + Vector3(0, 0, 3))
	_pruef(not main.netzwelt.neulinge.has(ada), "der erste gemeinsame Baum zählt")
	l = await _bis_schritt(ada, 2, "der gemeinsame Baum liegt")
	_pruef(l[5] == 1, "auch Ada hat ihren Mieter: %s" % l[5])
	main._set_carry_list(ada, [[1, 5.0], [1, 5.0]])
	l = await _bis_schritt(ada, 3, "Holz auf dem Rücken")
	await _setz(ada, main.kreise.orte(main.SPAWN)[0].pos + Vector3(0, 0.3, 0))
	l = await _bis_schritt(ada, 4, "verkauft")
	await _sieht(ada, "main.tutor.reden()")
	l = await _bis_schritt(ada, 999, "fertig")
	_pruef(l[3] and int(main.inv[ada].get("melone", 0)) == 3, "Einführung fertig, drei Melonen von Opa")
