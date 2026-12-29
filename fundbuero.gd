extends "res://campwesen.gd"
## Update 213: das Fundbüro an der Südstraße. Alles, was ihr oder die Affen verliert, landet in einem vollgestopften Regal. Zacharias mit den drei
## Hüten verwaltet es. Verloren heißt: Stämme und Sachen, die sonst einfach verschwinden würden, also
## - was am Boden zu alt wird (main.MAX_DROPS) oder VERGESSEN_S lang weit weg von allen liegt (auch das Holz, das Affen fallen lassen),
## - was beim Beenden noch am Boden liegt (kommt in den Spielstand, siehe zum_speichern).
## Wert, Zone und Güte der Stämme bleiben genau gleich, das Regal macht nichts teurer. Einmal am Camp-Tag hält er etwas Seltsames hoch und fragt, ob
## es dir gehört. Der Host führt Buch: main.prog.fundbuero {h: [[Zone, Wert, Güte], ...], i: {Item: Anzahl}, frag: {Name: Camp-Tag}}

const VOLL := 300              # Adrian 29.12.: "Das Fundbüro soll mehr Stämme sammeln behalten können"
const VERGESSEN_S := 300.0
const FERN := 45.0
const TAKT := 2.0
const JE_TAKT := 2
const SICHT := 70.0
## Was er hochhält: [Modell, Frage, Antwort auf Ja, Antwort auf Nein]
const DINGE := [
	["MarWecker", "Dieser Wecker klingelt nur, wenn niemand zuhört. Deiner?", "Dann stell ihn bitte leiser. Er hat mich gestern fast geweckt.", "Ehrlich von dir! Er gehört dem Huhn. Es weiß das nur nicht."],
	["MarEnte", "Eine Ente. Sie sagt, sie kennt dich.", "Sie sagt, du schuldest ihr noch Brot.", "Die Ente ist jetzt beleidigt. Ich rede mit ihr."],
	["MarBuch", "Ein Tagebuch. Auf jeder Seite steht: Heute Holz. Deins?", "Ich habe nicht hineingeschaut. Seite zwölf ist die beste.", "Dann ist es Opas. Oder das vom Specht."],
	["MarBallon", "Ein Ballon. Er kam ganz allein herein und hat gegrüßt.", "Halt ihn gut fest. Er will eigentlich nach Hause.", "Dann darf er bei mir bleiben. Er ist sehr still."],
	["MarTopf", "Eine Blume. Sie hat heute schon dreimal seufzend geschaut.", "Sprich mit ihr. Aber nicht über Schafe.", "Gut. Ich hätte sie auch nur sehr ungern hergegeben."],
	["MarSchirm", "Ein Schirm mit genau einem Loch. Genau in der Mitte.", "Dann ist dein Scheitel also immer nass!", "Schade. Ich suche seit Jahren jemanden mit nassem Scheitel."],
	["MarTrommel", "Eine Trommel. Sie spielt nachts allein. Gehört die dir?", "Bitte nimm sie nur tagsüber mit. Nachts ist sie im Dienst.", "Das hat sie auch gesagt."],
	["MarKanne", "Diese Kanne gießt nach oben. Bestimmt ist sie von dir.", "Das dachte ich mir. Du siehst aus wie jemand, der nach oben gießt.", "Dann ist sie vom Mond. Ich schreibe es auf."],
]
const GRUSS := ["Nichts anfassen! Außer deinen Sachen. Welche sind das?", "Heute gefunden: drei Knöpfe und ein Dienstag.", "Ordnung ist, wenn ich weiß, dass es irgendwo ist.", "Mein vierter Hut ist weg. Ausgerechnet hier!", "Bitte eine Nummer ziehen. Die Nummern sind auch weg."]

var stapel: MultiMeshInstance3D
var auslage := {}               # Item -> Knoten auf der Theke
var hebt: Node3D                # das Ding in seiner Hand
var hebt_t := 0.0
var alter := {}                 # Host: Stamm-Nummer -> Sekunden, die er weit weg von allen liegt
var acc := 0.0
var stand := ""
var gruss_t := 0.0
var antwort := ""


func _init() -> void:
	PLATZ = AABB(Vector3(-3.3, 0, -2.6), Vector3(6.6, 3.6, 4.6))


func buch() -> Dictionary:
	var d = main.prog.get("fundbuero", {})
	return d if d is Dictionary else {}


func holz() -> Array:
	return buch().get("h", [])


func sachen() -> Dictionary:
	return buch().get("i", {})


func offen() -> bool:
	return int(main.unlocked_zone) >= 2


func bauen() -> void:
	node = Node3D.new()
	node.name = "Fundbuero"
	main.add_child(node)
	main.lager_platz(node, PLATZ)
	fk.kollision(node, [[Vector3(5.8, 3.0, 1.15), Vector3(0, 1.5, 0.95)], [Vector3(2.6, 1.05, 0.7), Vector3(0, 0.5, -1.35)]])
	if headless:
		return
	fk.teil(node, GLB, "FundRegal", Vector3(0, 0, 0.5)).visibility_range_end = 120.0
	fk.teil(node, GLB, "FundTheke", Vector3(0, 0, -1.35)).visibility_range_end = 90.0
	fk.kiste(node, Vector3(3.6, 0.62, 0.08), Vector3(0, 3.62, -0.02), Color(0.42, 0.27, 0.15))
	fk.schild(node, "FUNDBÜRO", Vector3(0, 3.66, -0.075), 84, Color(1.0, 0.9, 0.62))
	fk.schild(node, "Alles da. Irgendwo.", Vector3(0, 3.44, -0.075), 30, Color(0.95, 0.88, 0.75))
	stapel = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.mesh = main.log_mesh
	mm.instance_count = 15
	for i in 15:   # eine Pyramide neben der Theke: 5, 4, 3, 2, 1
		var reihe := 0
		var r := i
		while r >= 5 - reihe:
			r -= 5 - reihe
			reihe += 1
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(1.75 + (r + reihe * 0.5) * 0.3, 0.16 + reihe * 0.26, -1.25)))
	mm.visible_instance_count = 0
	stapel.multimesh = mm
	stapel.visibility_range_end = 70.0
	node.add_child(stapel)
	mensch("Verwalter", 3.1)
	main.remove_child(w.n)
	node.add_child(w.n)
	w.n.position = Vector3(-0.2, 0, -0.45)
	stapel.material_override = main.log_mat


# ---------------------------------------------------------------- Host: einsammeln

## main._server_spawn_drop räumt den ältesten Stamm weg: der ist nicht verloren, er liegt hier. art = "holz" oder Item
func gefunden(art: String, zone: int, wert: float, guete: int) -> bool:
	if art == "seite":
		return false
	var d := buch().duplicate(true)
	if art == "holz":
		var h: Array = d.get_or_add("h", [])
		if h.size() >= VOLL:
			return false
		h.append([zone, wert, guete])
	else:
		var i: Dictionary = d.get_or_add("i", {})
		if int(i.get(art, 0)) >= 99:
			return false
		i[art] = int(i.get(art, 0)) + 1
	main.prog["fundbuero"] = d
	stand = ""
	return true


## Der Stamm mit dieser Nummer wandert vom Boden ins Regal
func einlagern(id: int, geworfen := false) -> bool:
	if not main.drops.has(id) or (main.drops[id].has("von") and not geworfen):
		return false
	if not gefunden(str(main.drops[id].type), int(main.drop_zone.get(id, 0)), float(main.drop_val.get(id, 10.0)), int(main.guete.drop_q.get(id, 1))):
		return false
	main.drop_val.erase(id)
	main.drop_zone.erase(id)
	main.guete.drop_q.erase(id)
	return true


## Vergessenes: liegt lange da, und niemand ist in der Nähe
func _suchen() -> void:
	var leute: Array = main.players_node.get_children().map(func(p): return main._flat(p.global_position))
	leute.append_array(main.workers.map(func(x): return main._flat(x.pos)) if not main.workers.is_empty() and main.workers[0].has("pos") else [])
	var n := 0
	for id in main.drops.keys():
		var p: Vector3 = main._flat(main.drops[id].node.position)
		if leute.any(func(q): return q.distance_to(p) < FERN):
			alter.erase(id)
			continue
		alter[id] = float(alter.get(id, 0.0)) + TAKT
		if alter[id] > VERGESSEN_S and n < JE_TAKT and einlagern(id):
			n += 1
			alter.erase(id)
			main.remove_drop.rpc(id)
	for id in alter.keys():
		if not main.drops.has(id):
			alter.erase(id)
	if n > 0:
		main.sync_prog.rpc(main.prog)


## Nur für die Datei: was beim Speichern noch am Boden liegt, steht beim nächsten Laden im Regal. Im laufenden Spiel ändert sich nichts
func zum_speichern() -> Dictionary:
	var d := buch().duplicate(true)
	var h: Array = d.get_or_add("h", [])
	var it: Dictionary = d.get_or_add("i", {})
	for id in main.drops:
		var art: String = main.drops[id].type
		if art == "holz":
			if h.size() < VOLL:
				h.append([int(main.drop_zone.get(id, 0)), float(main.drop_val.get(id, 10.0)), int(main.guete.drop_q.get(id, 1))])
		elif art != "seite":
			it[art] = mini(99, int(it.get(art, 0)) + 1)
	return d


# ---------------------------------------------------------------- Abholen

@rpc("any_peer", "call_local", "reliable")
func req_holen(was: String) -> void:
	if not host():
		return
	var id: int = main._sender()
	if main._player(id) == null or not fk.steht_bei(id, node, 7.0):
		return
	var d := buch().duplicate(true)
	if was == "holz":
		var lst: Array = main.carry_list.get(id, [])
		var frei: int = main.bag_cap(id) - lst.size()
		var h: Array = d.get("h", [])
		var n := mini(frei, h.size())
		if n <= 0:
			main._tell(id, "Dein Rucksack ist voll. Bring das Holz erst weg, hier geht nichts verloren.")
			return
		for i in n:
			var s: Array = h.pop_back()
			lst.append([int(s[0]), float(s[1]), int(s[2])])
		main._set_carry_list(id, lst)
	else:
		var it: Dictionary = d.get("i", {})
		var n := int(it.get(was, 0))
		if n <= 0 or not main.ITEMS.has(was):
			return
		it.erase(was)
		main._give(id, was, n)
	main.prog["fundbuero"] = d
	main.sync_prog.rpc(main.prog)
	geholt.rpc(was)


@rpc("authority", "call_local", "reliable")
func geholt(_was: String) -> void:
	stand = ""
	if main.overlay_kind == "fk_Fundbuero":
		main._fill_overlay.call_deferred()
	if headless or w.is_empty():
		return
	main.play_sfx("klack", node.global_position, -4.0)
	sag(tr(["Bitte hier unterschreiben. Der Stift ist leider weg.", "Und tschüss, ihr Lieben! Passt auf euch auf!", "Ich wusste, dass es jemandem gehört!"].pick_random()))


func heute_gefragt() -> bool:
	return int(buch().get("frag", {}).get(fk.ich(), -1)) == tag()


func ding() -> Array:
	return DINGE[(tag() * 3 + 1) % DINGE.size()]


@rpc("any_peer", "call_local", "reliable")
func req_antwort(ja: bool) -> void:
	if not host():
		return
	var id: int = main._sender()
	var nm: String = main._pname(id)
	var d := buch().duplicate(true)
	var fr: Dictionary = d.get_or_add("frag", {})
	if int(fr.get(nm, -1)) == tag() or not fk.steht_bei(id, node, 7.0):
		return
	fr[nm] = tag()
	main.prog["fundbuero"] = d
	if not ja:   # wer ehrlich ist, bekommt eine Kleinigkeit
		main._give(id, ["banane", "kokos", "melone"][tag() % 3], 1)
	main.sync_prog.rpc(main.prog)
	zeigt.rpc(DINGE.find(ding()), ja)


@rpc("authority", "call_local", "reliable")
func zeigt(i: int, ja: bool) -> void:
	antwort = DINGE[clampi(i, 0, DINGE.size() - 1)][2 if ja else 3]
	if main.overlay_kind == "fk_Fundbuero":
		main._fill_overlay.call_deferred()
	if headless or w.is_empty():
		return
	_heben(i)
	sag(tr(antwort))


func _heben(i: int) -> void:
	if hebt:
		hebt.queue_free()
	hebt = fk.teil(w.arm_r, GLB, DINGE[i][0], Vector3(0, -0.62, 0.0))
	hebt.rotation.x = PI
	hebt.scale = Vector3.ONE * 0.8
	hebt_t = 7.0


# ---------------------------------------------------------------- Zeigen

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null or main.local_player == null:
		return
	acc += delta
	if acc > TAKT:
		acc = 0.0
		if host():
			_suchen()
		if not headless:
			_abgleich()
	if headless or not fk.nah(node, SICHT):
		return
	var t := Time.get_ticks_msec() * 0.001
	hebt_t = maxf(0.0, hebt_t - delta)
	if hebt and hebt_t <= 0.0:
		hebt.queue_free()
		hebt = null
	var l: Vector3 = node.to_local(main.local_player.global_position) - w.n.position
	var nah := l.length() < 9.0 and l.z < 0.5
	var sucht := not nah and not redet()
	w.n.rotation.y = lerp_angle(w.n.rotation.y, PI if sucht else atan2(-l.x, -l.z), minf(1.0, delta * 3.0))   # allein wühlt er im Regal
	w.n.position.x = lerpf(w.n.position.x, sin(t * 0.25) * 1.6 if sucht else -0.2, minf(1.0, delta * 1.5))
	schritt_t = t * 5.0
	FIGUREN.schritt(w.beine, schritt_t, 0.35 * float(sucht) * absf(cos(t * 0.25)))
	w.arm_l.rotation.x = 1.7 + sin(t * 4.0) * 0.5 if sucht else sin(t * 1.3) * 0.08
	w.arm_r.rotation.x = 2.7 if hebt else (1.7 - sin(t * 4.0) * 0.5 if sucht else (1.1 + sin(t * 7.0) * 0.25 if redet() else 0.06))
	w.kopf.rotation = Vector3(0.1 * sin(t * 2.0), 0, sin(t * 1.1) * 0.1)
	gruss_t -= delta
	if nah and l.length() < 5.5 and gruss_t <= 0.0 and not redet() and main.overlay_kind == "":
		gruss_t = 70.0
		sag(tr(GRUSS.pick_random()))
	rede_tick(delta)


func _abgleich() -> void:
	var key := "%d%s" % [holz().size(), sachen()]
	if key == stand:
		return
	stand = key
	stapel.multimesh.visible_instance_count = mini(15, holz().size())
	for k in auslage:
		auslage[k].queue_free()
	auslage = {}
	for k in sachen():
		if auslage.size() < 4 and main.ITEMS.has(k):
			var mi := MeshInstance3D.new()
			main.item_modell(mi, k, 0.55)
			mi.position = Vector3(-1.75 - auslage.size() * 0.42, 0.02, -1.3 + 0.25 * (auslage.size() % 2))
			mi.visibility_range_end = 40.0
			node.add_child(mi)
			auslage[k] = mi


func target(_pos: Vector3) -> Array:
	if node == null or not fk.nah(node, 5.0):
		return []
	return ["regal"] if fk.schaut(node.global_transform * Vector3(0, 1.3, -1.35), 4.2, 0.82) else []


func prompt(_t: Array) -> String:
	return "[E] Im Fundbüro nachfragen"


func use(_t: Array) -> void:
	antwort = ""
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: Node = main.overlay_body
	kopf("FUNDBÜRO", "Hier liegt alles, was ihr oder die Affen verloren habt.")
	var ra: GridContainer = g.raster(body)
	if not holz().is_empty():
		g.kachel(ra, "st_truhe", g.GOLD, tr("%d von %d Stämmen") % [holz().size(), VOLL], "Sie sind genauso viel wert wie vorher.", [["Mitnehmen", true, func(): req_holen.rpc_id(1, "holz")]])
	for k in sachen():
		if main.ITEMS.has(k):
			g.kachel(ra, "item_" + k, g.GOLD, tr(main.ITEMS[k].name), tr("Hier für dich: %d Stück") % int(sachen()[k]), [["Mitnehmen", true, func(): req_holen.rpc_id(1, k)]])
	if holz().is_empty() and sachen().is_empty():
		g.hinweis(body, "Gerade fehlt nichts. Zacharias ist ein bisschen traurig darüber.")
	if antwort != "":
		g.hinweis(body, antwort)
	elif not heute_gefragt():
		g.hinweis(body, ding()[1])
		var r: HBoxContainer = main._row(body)
		main._btn(r, "Ja, das ist meins!", true, func(): req_antwort.rpc_id(1, true))
		main._btn(r, "Nein, ganz ehrlich nicht.", true, func(): req_antwort.rpc_id(1, false))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("fundbuero")
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	var last: Array = main.carry_list.get(1, []).duplicate(true)
	main.prog["fundbuero"] = {}
	lp.global_position = node.global_transform * Vector3(0, 0.2, -3.2)
	main._set_carry_list(1, [])
	for i in VOLL + 3:
		gefunden("holz", 2, 55.5, 2)
	if holz().size() != VOLL:
		f.append("fundbuero regal %d" % holz().size())
	gefunden("kokos", 0, 0, 1)
	req_holen("holz")
	var l: Array = main.carry_list.get(1, [])
	if l.size() != main.bag_cap(1) or holz().size() != VOLL - l.size() or l[0][0] != 2 or absf(l[0][1] - 55.5) > 0.01 or l[0][2] != 2:
		f.append("fundbuero holz kommt nicht genau zurück: %d im Rucksack, %d im Regal" % [l.size(), holz().size()])
	var k := int(main.inv.get(1, {}).get("kokos", 0))
	req_holen("kokos")
	req_holen("kokos")
	if int(main.inv.get(1, {}).get("kokos", 0)) != k + 1:
		f.append("fundbuero kokos doppelt")
	# ein echter Stamm vom Boden: einlagern und beim Speichern mitzählen
	main.prog["fundbuero"] = {}
	var id: int = main.next_drop_id
	main._server_spawn_drop(LP.MITTE + Vector3(400, 0, 0), "holz", 77.0, 3)
	var vorher: int = main.drops.values().filter(func(x): return x.type == "holz").size()
	if zum_speichern().h.size() != mini(VOLL, vorher) or not holz().is_empty():
		f.append("fundbuero speichern")
	alter[id] = VERGESSEN_S
	_suchen()
	if main.drops.has(id) or not holz().any(func(x): return x[0] == 3 and x[1] == 77.0):
		f.append("fundbuero vergisst den vergessenen Stamm")
	req_antwort(false)
	if not heute_gefragt():
		f.append("fundbuero frage")
	main._set_carry_list(1, last)
	lp.global_position = war
	if alt == null:
		main.prog.erase("fundbuero")
	else:
		main.prog["fundbuero"] = alt
	return f


func posen() -> void:
	var fuelle := func():
		main.day_time = 0.45
		var h := []
		for i in 14:
			h.append([1, 20.0, 1])
		main.prog["fundbuero"] = {"h": h, "i": {"kokos": 3, "stiefel": 2, "melone": 1, "banane": 5}}
		stand = ""
		_abgleich()
	main.shot_posen.append(["fundbuero", func():
		fuelle.call()
		main._pose(node.global_transform * Vector3(1.6, 0.1, -6.4), node.global_transform * Vector3(0, 1.8, 0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["fundbuero_zeigt", func():
		main._pose(node.global_transform * Vector3(0.5, 0.1, -3.9), node.global_transform * Vector3(-0.2, 1.5, -0.4), 0.0)
		zeigt(1, true)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["fundbuero_fenster", func():
		antwort = ""
		fk.oeffnen(self)
		await get_tree().create_timer(0.8).timeout])
