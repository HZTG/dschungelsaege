extends "res://zielmodul.gd"
## Update 168 Geschenk einpacken: am Packtisch im Camp packst du etwas ein, trägst das Paket vor dir her und stellst es
## einem Freund vor die Hütte. Er packt es dort aus, auch wenn er erst morgen wiederkommt. Den Tisch gibt es, sobald zwei Spieler ein Grundstück haben.
## Daten: main.prog.pakete [{id, von, fuer, item, text, farbe, da: steht vor der Hütte}]. Nicht abgestellt = trägt der Absender.

const RINGE := [15.0, 18.0, 22.0, 26.0, 31.0, 36.0, 42.0, 48.0, 54.0]
const VOR_HAUS := Vector3(-2.35, 0, -3.1)
const JE_HAUS := 3
const TEXT_MAX := 60
const FARBEN := [["Weiß", Color(1, 1, 1)], ["Rosa", Color(1.0, 0.62, 0.75)], ["Blau", Color(0.55, 0.75, 1.0)], ["Grün", Color(0.62, 0.95, 0.55)]]

var wer_i := 0
var item_i := 0
var farbe_i := 0
var text := ""
var acc := 0.0
var stand := ""
var bilder := {}             # id -> Knoten
var pfeil: Label3D
var gesagt := {}             # Pakete für mich, die schon gemeldet sind


func st() -> Array:
	var l = main.prog.get("pakete", [])
	return l if l is Array else []


func ich() -> String:
	return main._pname(main._my_id())


func traegt(nm: String) -> Dictionary:
	for p in st():
		if not p.da and str(p.von) == nm:
			return p
	return {}


func vor_haus(nm: String) -> Array:
	return st().filter(func(p): return p.da and str(p.fuer) == nm)


func freunde_da() -> Array:
	return main.haus.namen().filter(func(n): return n != ich())


func bauen() -> void:
	PLATZ = AABB(Vector3(-0.9, 0.1, -1.0), Vector3(1.8, 1.4, 1.6))
	node = Node3D.new()
	node.name = "Packtisch"
	main.add_child(node)
	fk.kiste(node, Vector3(1.3, 0.08, 0.7), Vector3(0, 0.76, 0), Color(0.6, 0.4, 0.22))
	for x in [-0.55, 0.55]:
		for z in [-0.26, 0.26]:
			fk.kiste(node, Vector3(0.08, 0.74, 0.08), Vector3(x, 0.37, z), Color(0.42, 0.27, 0.15))
	for i in 3:  # Papierrollen
		fk.rolle(node, 0.07, 0.5, Vector3(-0.42 + i * 0.16, 0.87, 0.05), FARBEN[i + 1][1], 9, Vector3(PI / 2, 0, 0))
	fk.teil(node, "freunde", "Paket", Vector3(0.36, 0.81, 0.02), 0.3, 0.62)
	fk.kiste(node, Vector3(1.1, 0.26, 0.04), Vector3(0, 0.58, -0.37), Color(0.5, 0.32, 0.17))
	fk.schild(node, "PACKTISCH", Vector3(0, 0.58, -0.4), 34, Color(1, 0.9, 0.6))
	fk.kollision(node, [[Vector3(1.3, 0.85, 0.7), Vector3(0, 0.42, 0)]])
	pfeil = fk.schild(main, "Hier abstellen\n▼", Vector3.ZERO, 60, Color(1, 0.88, 0.35))
	pfeil.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pfeil.visible = false
	fk.verstecken(self)


## Erst wenn es einen Freund mit Grundstück gibt. Steht der Tisch einmal, bleibt er.
func offen() -> bool:
	return fk.orte_alle or main.haus.namen().size() >= 2 or main.prog.get("fk_platz", {}).has("Packtisch")


func _process(delta: float) -> void:
	if node == null or main == null or not main.in_game or main.prog.is_empty() or main.haus == null:
		return
	if offen():
		fk.setzen(self, 17.7)
	acc += delta
	if acc > 0.4:
		acc = 0.0
		if not headless:
			_abgleich()
			_melden()
	if not headless and not bilder.is_empty():
		_bewegen()


func _melden() -> void:
	for p in vor_haus(ich()):
		if not gesagt.has(int(p.id)):
			gesagt[int(p.id)] = true
			main.notify_local(tr("Vor deiner Hütte steht ein Päckchen von %s!") % p.von)


func _abgleich() -> void:
	var soll := str(st())
	if soll == stand:
		return
	stand = soll
	var neu := {}
	for p in st():
		neu[int(p.id)] = true
		if not bilder.has(int(p.id)):
			bilder[int(p.id)] = _paket(main, int(p.farbe))
	for id in bilder.keys():
		if not neu.has(id):
			bilder[id].queue_free()
			bilder.erase(id)


func _paket(eltern: Node3D, farbe: int) -> Node3D:
	var n := Node3D.new()
	eltern.add_child(n)
	for x in [["Paket", 0.0], ["PaketDeckel", 0.42]]:
		var m: MeshInstance3D = fk.teil(n, "freunde", x[0], Vector3(0, x[1], 0))
		var mat = m.get_active_material(0)
		if mat is BaseMaterial3D:
			mat = mat.duplicate()
			mat.albedo_color = FARBEN[clampi(farbe, 0, FARBEN.size() - 1)][1]
			m.set_surface_override_material(0, mat)
	return n


## Getragene Pakete vor dem Bauch, abgestellte vor der Hütte. Nah wackeln sie ein wenig.
func _bewegen() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var hoch := {}
	pfeil.visible = false
	for p in st():
		var n: Node3D = bilder.get(int(p.id))
		if n == null:
			continue
		var i: int = main.haus.index_von(str(p.fuer))
		if p.da:
			n.visible = i >= 0
			if i >= 0:
				var k := int(hoch.get(i, 0))
				hoch[i] = k + 1
				n.global_position = main.haus._welt(i, VOR_HAUS + Vector3(0, k * 0.62, 0))
				n.rotation = Vector3(0, k * 0.4 + sin(t * 9.0) * 0.06 * maxf(0.0, sin(t * 1.3 + k)), 0)
			continue
		var tr_ = null
		for s in main.players_node.get_children():
			if s.player_name == str(p.von):
				tr_ = s
		n.visible = tr_ != null
		if tr_ == null:
			continue
		var b: Basis = tr_.model.global_transform.basis.orthonormalized()
		n.global_transform = Transform3D(b, tr_.global_position + b * Vector3(0, 0.78 + sin(t * 7.0) * 0.015, -0.72))
		if tr_.is_local() and tr_.first_person:  # aus den eigenen Augen: kleiner und tiefer, sonst sieht man nichts
			n.global_transform = Transform3D(b.scaled(Vector3.ONE * 0.6), tr_.global_position + b * Vector3(-0.3, 0.62, -0.95))
		if tr_.is_local() and i >= 0:
			pfeil.visible = true
			pfeil.global_position = main.haus._welt(i, VOR_HAUS) + Vector3(0, 1.7 + vor_haus(str(p.fuer)).size() * 0.6 + absf(sin(t * 3.0)) * 0.25, 0)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_packen(fuer: String, item: String, karte: String, farbe: int) -> void:
	if not multiplayer.is_server() or not node.visible:
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	if not fk.steht_bei(s, node, 6.0) or fuer == nm or not fuer in main.haus.namen() or not traegt(nm).is_empty():
		return
	if st().filter(func(p): return str(p.fuer) == fuer).size() >= JE_HAUS:
		main._tell(s, "Vor dieser Hütte stehen schon drei Päckchen. Mehr passt nicht hin.")
		return
	if not nehmen(s, item):
		return
	var l := st()
	var id := 1
	for p in l:
		id = maxi(id, int(p.id) + 1)
	l.append({"id": id, "von": nm, "fuer": fuer, "item": item, "text": karte.strip_edges().strip_escapes().left(TEXT_MAX), "farbe": clampi(farbe, 0, FARBEN.size() - 1), "da": false})
	main.prog["pakete"] = l
	main.sync_prog.rpc(main.prog)
	fx.rpc(node.global_position + Vector3(0, 1.0, 0), "", "")
	main._tell(s, "Fertig verpackt! Stell es jetzt vor die Hütte von %s." % fuer)


@rpc("any_peer", "call_local", "reliable")
func req_abstellen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p := traegt(main._pname(s))
	if p.is_empty() or not _bei_haus(s, str(p.fuer)):
		return
	p["da"] = true
	main._stat(s, "geschenke", 1)
	main.sync_prog.rpc(main.prog)
	fx.rpc(main.haus._welt(main.haus.index_von(str(p.fuer)), VOR_HAUS) + Vector3(0, 0.5, 0), "", "")


@rpc("any_peer", "call_local", "reliable")
func req_auspacken() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var l := vor_haus(nm)
	if l.is_empty() or not _bei_haus(s, nm):
		return
	var p: Dictionary = l[-1]
	st().erase(p)
	if main.ITEMS.has(str(p.item)):
		main._give(s, str(p.item), 1)
	main.sync_prog.rpc(main.prog)
	fx.rpc(main.haus._welt(main.haus.index_von(nm), VOR_HAUS) + Vector3(0, (l.size() - 1) * 0.62 + 0.4, 0), str(p.item), str(p.text))
	main._tell(s, "Das war von %s!" % str(p.von))


func _bei_haus(peer: int, nm: String) -> bool:
	var i: int = main.haus.index_von(nm)
	var p = main._player(peer)
	return p != null and i >= 0 and main._flat(p.global_position).distance_to(main._flat(main.haus._welt(i, VOR_HAUS))) < 6.0


## Paket gepackt oder abgestellt (item leer), oder ausgepackt: Deckel fliegt weg, die Karte schwebt hoch
@rpc("authority", "call_local", "reliable")
func fx(o: Vector3, item: String, karte: String) -> void:
	if headless:
		return
	main.play_sfx("klingel" if item != "" else "pop", o, -2.0)
	main.chips(o, Color(1, 0.4, 0.5), 14)
	if item == "" or not main.ITEMS.has(item):
		return
	main.confetti_at(o + Vector3(0, 0.6, 0))
	main.float_text(o + Vector3(0, 1.2, 0), main.ITEMS[item].name, Color(1, 0.9, 0.4), 64)
	if karte != "":
		main.float_text(o + Vector3(0, 1.9, 0), karte, Color(1, 0.97, 0.88), 48)
	var d: Node3D = fk.teil(main, "freunde", "PaketDeckel", o)
	var tw := create_tween()
	tw.tween_property(d, "position", o + Vector3(0.7, 1.4, 0.2), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(d, "rotation", Vector3(1.2, 2.0, 2.4), 0.8)
	tw.tween_property(d, "position", o + Vector3(1.0, -0.4, 0.3), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(d, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(d.queue_free)


# ---------------------------------------------------------------- [E] und Fenster

func target(_pos: Vector3) -> Array:
	if node == null or main.haus == null or st().is_empty() and not node.visible:
		return []
	var p := traegt(ich())
	if not p.is_empty() and _schaut_haus(str(p.fuer), 3.2):
		return ["ab"]
	if not vor_haus(ich()).is_empty() and _schaut_haus(ich(), 3.2):
		return ["auf"]
	if node.visible and fk.nah(node, 5.0) and fk.schaut(node.to_global(Vector3(0, 0.75, 0)), 3.6, 0.87):
		return ["tisch"]
	return []


func _schaut_haus(nm: String, reich: float) -> bool:
	var i: int = main.haus.index_von(nm)
	return i >= 0 and fk.schaut(main.haus._welt(i, VOR_HAUS) + Vector3(0, 0.4, 0), reich + 0.8, 0.8)


func prompt(t: Array) -> String:
	match t[0]:
		"ab":
			return "[E] Päckchen vor die Hütte stellen"
		"auf":
			return "[E] Päckchen auspacken"
	return "[E] Geschenk einpacken" if traegt(ich()).is_empty() else "Bring dein Päckchen erst vor die Hütte."


func use(t: Array) -> void:
	match t[0]:
		"ab":
			req_abstellen.rpc_id(1)
		"auf":
			req_auspacken.rpc_id(1)
		_:
			if traegt(ich()).is_empty():
				fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	kopf("PACKTISCH", "Pack etwas ein und stell es einem Freund vor die Hütte.")
	var fr := freunde_da()
	var l := meine_sachen()
	if fr.is_empty() or l.is_empty():
		g.kachel(body, "auftrag", g.GOLD, "Noch nichts zu packen", "Dein Rucksack ist leer. Hol dir erst eine Sache zum Verschenken." if l.is_empty() else "Noch kein Freund hat hier ein Grundstück.", [], "card_off")
		return
	wer_i = wrapi(wer_i, 0, fr.size())
	item_i = wrapi(item_i, 0, l.size())
	farbe_i = wrapi(farbe_i, 0, FARBEN.size())
	var item: String = l[item_i]
	var fuer: String = fr[wer_i]
	g.kachel(body, "item_" + item if main.icon_tex("item_" + item) else "auftrag", g.GOLD, main.ITEMS[item].name, tr("Das bekommt %s.") % g.roh(fuer), [])
	var v: VBoxContainer = g.blatt(body)
	wahl(v, "Für:", fuer, func(d: int): wer_i += d)
	wahl(v, "Geschenk:", tr(main.ITEMS[item].name), func(d: int): item_i += d)
	wahl(v, "Papier:", tr(FARBEN[farbe_i][0]), func(d: int): farbe_i += d)
	textfeld(v, "Was steht auf der Karte?", text, TEXT_MAX, func(t: String): text = t)
	g.knopf(v, "Einpacken", true, func():
		req_packen.rpc_id(1, fuer, item, text, farbe_i)
		text = ""
		main.open_overlay(""))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("pakete")
	var haus = main.prog.get("haus")
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	var sicht := node.visible
	var npos := node.position
	node.position = main._flat(war)
	var nm: String = main._pname(1)
	node.visible = true
	main.prog["pakete"] = []
	main.prog["haus"] = {nm: {"st": 1}, "Freundin": {"st": 1}}
	main._give(1, "kokos", 1)
	var n0 := int(main.inv[1].get("kokos", 0))
	lp.global_position = node.position + Vector3(0, 0.2, 1.5)
	req_packen(nm, "kokos", "", 0)
	req_packen("Niemand", "kokos", "", 0)
	if not st().is_empty():
		f.append("pakete falscher empfänger")
	req_packen("Freundin", "kokos", "x".repeat(300), 99)
	req_packen("Freundin", "kokos", "", 0)
	if st().size() != 1 or int(main.inv[1].get("kokos", 0)) != n0 - 1 or str(st()[0].text).length() != TEXT_MAX or int(st()[0].farbe) != FARBEN.size() - 1:
		f.append("pakete packen %s" % str(st()))
	req_abstellen()
	if traegt(nm).is_empty():
		f.append("pakete von weitem abgestellt")
	lp.global_position = main.haus._welt(1, VOR_HAUS)
	req_abstellen()
	req_auspacken()
	if vor_haus("Freundin").size() != 1:
		f.append("pakete abstellen")
	if st().size() == 1:
		st()[0]["fuer"] = nm
	lp.global_position = main.haus._welt(0, VOR_HAUS)
	req_auspacken()
	if not st().is_empty() or int(main.inv[1].get("kokos", 0)) != n0:
		f.append("pakete auspacken")
	nehmen(1, "kokos")
	main._stat(1, "geschenke", -1)
	lp.global_position = war
	node.visible = sicht
	node.position = npos
	for x in [["pakete", alt], ["haus", haus]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return f


func posen() -> void:
	main.shot_posen.append(["packtisch", func():
		main.day_time = 0.45
		node.position = Vector3.ZERO
		node.visible = false
		fk.platz(node, PLATZ, RINGE, true, Vector3.INF, true)
		node.visible = true
		main._pose(node.to_global(Vector3(-0.8, 0.1, -3.4)), node.to_global(Vector3(0, 0.9, 0)), 0.0)])
	main.shot_posen.append(["packtisch_fenster", func():
		main.prog["haus"] = {ich(): {"st": 3}, "Lea": {"st": 3}}
		main.my_inv["kokos"] = 2
		fk.zeig_fenster(self)])
	main.shot_posen.append(["paket_huette", func():
		main.prog["haus"] = {ich(): {"st": 3}, "Lea": {"st": 3}}
		main.prog["pakete"] = [{"id": 1, "von": "Tom", "fuer": "Lea", "item": "kokos", "text": "", "farbe": 1, "da": true}, {"id": 2, "von": "Mia", "fuer": "Lea", "item": "kokos", "text": "", "farbe": 2, "da": true}, {"id": 3, "von": ich(), "fuer": "Lea", "item": "kokos", "text": "", "farbe": 3, "da": false}]
		_abgleich()
		main._pose(main.haus._welt(1, VOR_HAUS + Vector3(-0.6, 0.1, -4.2)), main.haus._welt(1, VOR_HAUS + Vector3(0, 1.0, 0)), 0.0)
		main.play_sfx("pop", Vector3.ZERO)
		await get_tree().create_timer(0.6).timeout])
