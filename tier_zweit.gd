extends Node
## Prüfung zu zweit: --host --port=7000 --tierzwei startet selbst ein zweites Spiel, das beitritt (Vorlage fern_zweit.gd).
## Beide sägen, stapeln, rennen Schnecken und werfen gemeinsam, der Gast schickt Post und löst das Foto-Rätsel des Hosts. Danach gleicher Stand (TIERZWEI ...).

var main: Node
var fk: Node
var fehler := []
var host_stand := {}


func _ready() -> void:
	name = "TierZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Wartet, bis f() wahr ist
func _bis(f: Callable, s: float) -> bool:
	while s > 0.0:
		if f.call():
			return true
		await _warte(0.1)
		s -= 0.1
	return false


func _pruef(gut: bool, was: String) -> void:
	print("TIERZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _stand() -> Dictionary:
	return {"turm": main.prog.get("wackelturm", {}), "wurf": main.prog.get("affenwurf", {}), "schnecken": main.prog.get("schnecken", {}), "foto": main.prog.get("fotoraetsel", {}), "geld": snappedf(main.money, 0.01), "saege": fk.zweisaege.gut, "post": [fk.tukanpost.satz, fk.tukanpost.wort]}


@rpc("any_peer", "reliable")
func frage() -> void:
	antwort.rpc_id(multiplayer.get_remote_sender_id(), _stand())


@rpc("authority", "reliable")
func antwort(s: Dictionary) -> void:
	host_stand = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


## Beide drücken im Spiel von allein: sägen im Takt, stapeln schief, Schnecke rufen, werfen
func _process(_d: float) -> void:
	if fk == null:
		return
	var sg: Node = fk.zweisaege
	if sg.taste() != "":
		var z: Array = sg.zug_bei(sg.uhr, sg.paar.find(main._my_id()))
		if float(z[1]) < 0.08 and int(z[0]) != sg.letzter:
			sg.druck(true)
	if fk.wackelturm.taste() != "" and fk.wackelturm.schwing(fk.wackelturm.uhr) * (1.0 if fk.wackelturm.lagen.size() % 4 < 2 else -1.0) > 0.45:  # immer auf die andere Seite, sonst steht er gerade
		fk.wackelturm.druck(true)
	if fk.schnecken.taste() != "" and randf() < 0.05:
		fk.schnecken.druck(true)
	if fk.affenwurf.taste() != "" and fk.affenwurf.uhr > 0.8:
		fk.affenwurf.druck(true)
	if multiplayer.is_server():  # der Host macht überall mit, wo der Gast anfängt
		_mit(sg.phase == "warte" and not main._my_id() in sg.paar, sg.orte[1] if sg.orte.size() == 2 else Vector3.ZERO, func(): sg.req_ran(sg.baum))
		var w: Node = fk.wackelturm
		_mit(w.phase == "warte" and w.spieler.size() == 1, w.wo(Vector3(1.0, 0.3, -2.6)) if w.node else Vector3.ZERO, func(): w.req_e())
		var sn: Node = fk.schnecken
		_mit(sn.phase == "wahl" and not sn.wahl.has(main._my_id()), sn.wo(Vector3(1.0, 0.3, -3.0)) if sn.node else Vector3.ZERO, func(): sn.req_ran())


func _mit(soll: bool, p: Vector3, f: Callable) -> void:
	if soll:
		main.local_player.global_position = Vector3(p.x, 0.3, p.z)
		f.call()


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	if multiplayer.is_server():
		main.unlocked_zone = 6
		main.prog["neu216"] = fk.wildtiere.REIHE216.map(func(r): return r[0])
		main.prog["fotowand"] = {"liste": [], "album": [{"id": 77, "von": main._pname(1), "motiv": "", "p": [20.0, 300.0]}]}
		main.prog["fotoraetsel"] = {"id": 77, "von": main._pname(1), "p": [20.0, 300.0], "tag": fk.camp_tag(), "gef": ""}
		main.sync_prog.rpc(main.prog)
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--tierzwei"])
		await _bis(func(): return has_meta("fertig"), 500.0)
		_pruef(has_meta("fertig"), "Gast ist fertig geworden")
		print("TIERZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _hin(m: Node, l: Vector3) -> void:
	main.local_player.global_position = m.wo(l + Vector3(0, 0.3, 0))


func _gast() -> void:
	for nm in ["affenwurf", "wackelturm", "tukanpost", "schnecken", "otterbach", "fotoraetsel", "kapimehr"]:
		var m: Node = fk.get(nm)
		_pruef(await _bis(func(): return m.node != null and m.node.visible, 40.0), "%s steht" % nm)
	var sg: Node = fk.zweisaege
	var b := -1
	for i in main.t_size.size():
		if main.t_size[i] == 2 and main.t_zone[i] == 1 and main.t_state[i] == 0 and not sg._plaetze(main.tree_info(i), main.tree_pos(i) + Vector3(3, 0, 0), i).is_empty():
			b = i
			break
	main.local_player.global_position = main.tree_pos(b) + Vector3(main.tree_r(b) + 2.0, 0.3, 0)
	await _warte(1.5)
	sg.req_ran.rpc_id(1, b)
	_pruef(await _bis(func(): return sg.phase == "saegen", 8.0) and sg.paar.min() > 0, "zwei Menschen an der Säge %s" % [sg.paar])
	_pruef(await _bis(func(): return sg.phase == "", 30.0) and main.t_state[b] != 0, "Riese fällt, %d gute Züge" % sg.gut)
	var w: Node = fk.wackelturm
	_hin(w, Vector3(-1.0, 0, -2.6))
	await _warte(1.0)
	w.req_e.rpc_id(1)
	_pruef(await _bis(func(): return w.phase == "zug", 20.0) and w.spieler.size() == 2, "Wackelturm zu zweit")
	_pruef(await _bis(func(): return w.phase == "kippt", 90.0), "Turm fällt")
	await _warte(1.0)
	_pruef(w.daten().get("h", {}).size() == 1, "einer trägt den Hut")
	var sn: Node = fk.schnecken
	_hin(sn, Vector3(-1.0, 0, -3.0))
	await _warte(1.0)
	sn.req_ran.rpc_id(1)
	_pruef(await _bis(func(): return sn.phase == "lauf", 30.0) and sn.wahl.size() == 2, "Schneckenrennen zu zweit")
	_pruef(await _bis(func(): return sn.phase == "ziel", 120.0), "eine Schnecke kommt an")
	var a: Node = fk.affenwurf
	_hin(a, a.SCHEIBE + Vector3(0, 0, -2.0))
	await _warte(1.0)
	a.req_ran.rpc_id(1)
	_pruef(await _bis(func(): return a.weite > 0.0 and a.phase == "da", 25.0), "Fips fliegt %.1f m" % a.weite)
	var t: Node = fk.tukanpost
	_hin(t, Vector3(0, 0, -2.0))
	await _warte(1.0)
	t.req_post.rpc_id(1, 1, 4)
	_pruef(await _bis(func(): return t.phase == "da", 20.0) and t.an_id == 1 and t.satz == 4, "Post kommt beim Host an")
	var f: Node = fk.fotoraetsel
	main.local_player.global_position = Vector3(22, 0.3, 301)
	await _warte(1.0)
	var bild := Image.create(64, 36, false, Image.FORMAT_RGB8).save_jpg_to_buffer(0.8)
	fk.fotos.req_foto.rpc_id(1, bild, "baum")
	_pruef(await _bis(func(): return not f.laeuft(), 6.0) and str(f.daten().get("gef", "")) == fk.ich(), "Foto-Rätsel gelöst")
	await _warte(3.0)
	frage.rpc_id(1)
	await _bis(func(): return not host_stand.is_empty(), 10.0)
	_pruef(str(_stand()) == str(host_stand), "gleicher Stand: Gast %s, Host %s" % [_stand(), host_stand])
