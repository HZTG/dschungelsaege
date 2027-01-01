extends "res://zielmodul.gd"
## Update 224: Dein Haus lohnt sich. Wer ein Bett hat, wacht beim Start in seinem Haus auf (schlafplatz.gd), die schönsten Funde stehen von selbst
## im Regal (haus.gd _andenken), und jeden Morgen liegt etwas Kleines vor der Tür. Wer einem Besucher geholfen hat (hausgast.gd), bekommt von ihm Dank.
## Daten: main.prog.hausmorgen {Name: Camp-Tag, an dem zuletzt etwas aufgehoben wurde}. Was daliegt, folgt aus Name und Tag, alle sehen dasselbe

const ORT := Vector3(0.62, 0, -0.55)     # neben der Haustür, vor der Vorderwand
## [Datei, Modell, Größe, Ding (leer = nur zum Freuen), was du sagst]
const MORGEN := [
	["fruechte", "Banane", 0.55, "banane", "Eine Banane! Jemand hat schon probiert."],
	["spass", "Kram_gartenzwerg", 0.9, "", "Ein Zwerg. Der passt heute auf."],
	["fruechte", "Kokos", 0.5, "kokos", "Eine Kokosnuss. Die ist bestimmt gerollt."],
	["kunden", "M_boot", 0.32, "", "Ein winziges Boot. Wo ist der winzige Kapitän?"],
	["berufe", "Setzling", 0.6, "samen", "Ein kleiner Baum will bei mir wohnen."],
	["orte7", "BadEnte", 1.3, "", "Eine Ente. Sie sagt nichts. Ich auch nicht."],
	["fruechte", "Melone", 0.45, "melone", "Eine Melone. Hat die geklingelt?"],
	["spass", "Kram_teekanne", 0.9, "", "Noch warm! Wer war das?"],
]

var da := {}                 # Haus -> [Knoten, Schlüssel]
var acc := 0.0
var heim := 0                # 0 wartet, 1 liegt im Bett, 2 fertig
var heim_t := 0.0
var start := Vector3.INF


func offen() -> bool:
	return main.haus != null and main.haus.stufe(fk.ich()) >= 1


func tag() -> int:
	return int(main.draussen.klima.tage())


## Was heute vor der Tür von nm liegt: eine Zeile wie in MORGEN, dazu [5] = von wem. [] = nichts mehr
func heute(nm: String) -> Array:
	if nm == "" or main.haus.stufe(nm) < 1 or int(main.prog.get("hausmorgen", {}).get(nm, -1)) == tag():
		return []
	var wer := str(main.prog.get("hausgast", {}).get(nm, {}).get("dank", ""))
	if fk.hausgast.GAESTE.has(wer):
		return ["leben224", "Zucker", 1.0, "banane", "", wer]
	return MORGEN[posmod(hash(nm) + tag() * 3, MORGEN.size())] + [""]


func wo(i: int) -> Vector3:
	var g: Dictionary = main.haus.grund[i]
	var st := int(g.st)
	return main.haus._welt(i, main.haus.HAUS_POS + ORT + Vector3(0.0 if st == 3 else 0.4, main.haus.BODEN[3] if st == 3 else 0.0, -(fk.hausbesuch.WAND[st] if st >= 2 else 1.5)))


@rpc("any_peer", "call_local", "reliable")
func req_nehmen() -> void:
	if not host():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var i: int = main.haus.index_von(nm)
	var p = main._player(s)
	if i < 0 or i >= main.haus.grund.size() or p == null or main._flat(p.global_position).distance_to(main._flat(wo(i))) > 5.0:
		return
	nehmen(s, nm)


func nehmen(s: int, nm: String) -> bool:
	var d := heute(nm)
	if d.is_empty():
		return false
	var alle := daten("hausmorgen")
	alle[nm] = tag()
	if d[5] != "":
		main.prog.hausgast[nm].erase("dank")
	if d[3] != "":
		main._give(s, d[3], 1)
	main.sync_prog.rpc(main.prog)
	nehmen_fx.rpc(s, nm, d)
	return true


## Es hüpft ihm in die Hände, und er sagt etwas dazu
@rpc("authority", "call_local", "reliable")
func nehmen_fx(peer: int, nm: String, d: Array) -> void:
	var p = main._player(peer)
	var i: int = main.haus.index_von(nm)
	if headless or p == null or i < 0 or d.size() < 6:
		return
	var n := _bauen(d)
	main.add_child(n)
	var von := wo(i)
	n.global_position = von
	n.create_tween().tween_method(func(t: float):
		if is_instance_valid(p):
			n.global_position = von.lerp(p.global_position + Vector3(0, 1.1, 0), t) + Vector3(0, sin(t * PI) * 0.5, 0)
			n.scale = Vector3.ONE * (1.0 - 0.7 * t * t), 0.0, 1.0, 0.55).finished.connect(n.queue_free)
	main.play_sfx("pop", von, -4.0, 1.2)
	fk.team.quatsch.sagen(peer, tr(d[4]) if d[5] == "" else tr("Ein Dankeschön von %s! Mit Banane.") % fk.hausgast.GAESTE[d[5]][0], 4.0)


func _bauen(d: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "VorDerTuer"
	fk.teil(n, d[0], d[1], Vector3.ZERO, 0.4, d[2])
	if d[5] != "":  # im Schälchen von neulich liegt eine Banane
		fk.teil(n, "fruechte", "Banane", Vector3(-0.1, 0.2, 0), 0.4, 0.4)
	elif d[1] == "Banane":
		(n.get_child(0) as Node3D).position.y = 0.09
	return n


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.haus == null or main.haus.grund.is_empty() or main.local_player == null or main.draussen == null:
		heim = 0
		start = Vector3.INF
		return
	if heim < 2:
		_heim(delta)
	acc += delta
	if acc < 0.7 or headless:
		return
	acc = 0.0
	for i in main.haus.grund.size():
		var d := heute(main.haus.grund[i].name)
		if main.day_time < 0.24:  # nachts liegt noch nichts da
			d = []
		var k := "%s %s" % [main.haus.grund[i].st, d]
		if da.get(i, [null, ""])[1] == k:
			continue
		if da.has(i) and is_instance_valid(da[i][0]):
			da[i][0].queue_free()
		var n: Node3D = null
		if not d.is_empty():
			n = _bauen(d)
			main.add_child(n)
			n.global_position = wo(i)
			n.rotation.y = main.haus.grund[i].node.rotation.y
		da[i] = [n, k]


## Beim Start liegt man im eigenen Bett, steht nach einem Moment auf und ist zu Hause. Wer schon losgelaufen ist, läuft einfach weiter
func _heim(delta: float) -> void:
	var lp = main.local_player
	if main.haus.platziert == 0 or main.prog.is_empty():
		if lp.velocity.length() > 1.5 and lp.is_on_floor():
			heim = 2
		return
	var sp: Node = fk.schlafplatz
	if heim == 0:
		if pruef() or not main.tutor.fertig() or sp.bett(main.haus.index_von(fk.ich())) == null or main.film.an or main._flat(lp.global_position).distance_to(main._flat(main.SPAWN)) > 5.0:
			heim = 2
			return
		heim = 1
		heim_t = 0.0
		sp.req_bett.rpc_id(1, true)
		return
	if not is_instance_valid(main.menues.lade_ebene):  # erst wenn das Ladebild weg ist
		heim_t += delta
	if heim_t > 3.0:
		heim = 2
		if sp.liege.has(main._my_id()) and not sp.nacht():
			sp.aufstehen()
			fk.team.quatsch.sagen(main._my_id(), tr("Zu Hause schläft es sich am besten!"), 3.0)


## Bei Prüfung und Bildern bleibt jeder, wo er hingestellt wird
func pruef() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(a): return a in ["--shot", "--selftest", "--koopzwei", "--bot"] or str(a).begins_with("--koop"))


func target(_p: Vector3) -> Array:
	var i: int = main.haus.index_von(fk.ich())
	if headless or not da.has(i) or not is_instance_valid(da[i][0]):
		return []
	return ["tuer"] if fk.schaut(da[i][0].global_position + Vector3(0, 0.2, 0), 3.2, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Aufheben"


func use(_t: Array) -> void:
	req_nehmen.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var nm: String = main._pname(1)
	var alt := [main.prog.get("haus"), main.prog.get("hausmorgen"), main.prog.get("hausgast"), main.inv.get(1, {}).duplicate(), main.prog.get("museum")]
	for d in MORGEN:
		if d[3] != "" and not main.ITEMS.has(d[3]) or main.glb_mesh("res://models/%s.glb" % d[0], d[1]) == null:
			f.append("hausmorgen %s" % d[1])
	main.prog["hausmorgen"] = {}
	main.prog["hausgast"] = {nm: {"tag": 0, "wer": "", "mit": [], "dank": "Opa"}}
	main.prog["haus"] = {nm: {"st": 0, "holz": 0.0, "m": {}}}
	if nehmen(1, nm):
		f.append("hausmorgen ohne Haus")
	main.prog.haus[nm] = {"st": 2, "holz": 0.0, "m": {"bett": 1}}
	main.haus.auffrischen()
	if heute(nm)[5] != "Opa" or not nehmen(1, nm) or nehmen(1, nm) or main.prog.hausgast[nm].has("dank"):
		f.append("hausmorgen Dank")
	main.prog["museum"] = {"stuecke": [], "funde": ["saege", "schuh", "quatsch", "feder"]}
	if main.haus.regalfunde() != ["schuh", "feder", "saege"]:
		f.append("hausmorgen Regal %s" % [main.haus.regalfunde()])
	# das eigene Bett: hinlegen, aufstehen
	var sp: Node = fk.schlafplatz
	var war: Dictionary = sp.liege.duplicate()
	var i: int = main.haus.index_von(nm)
	var p = main.local_player
	var po: Vector3 = p.global_position
	sp.liege = {}
	if sp.bett(i) == null:
		f.append("hausmorgen kein Bett")
	else:
		p.global_position = sp.neben(sp.ZUHAUSE + i)
		sp.ms.clear()
		sp.req_bett(false)
		if sp.liege.get(1, 0) != sp.ZUHAUSE + i or absf(sp.neben(sp.ZUHAUSE + i).distance_to(sp.bett(i).global_position) - 0.87) > 0.1:
			f.append("hausmorgen liegt nicht %s" % sp.liege)
		sp.req_liegen(false)
	sp.stand_fx(war, 0)
	p.global_position = po
	main.inv[1] = alt[3]
	for k in [["haus", 0], ["hausmorgen", 1], ["hausgast", 2], ["museum", 4]]:
		if alt[k[1]] == null:
			main.prog.erase(k[0])
		else:
			main.prog[k[0]] = alt[k[1]]
	main.haus.auffrischen()
	return f


func posen() -> void:
	var nm: String = fk.ich()
	var h: Node = main.haus
	var schau := func(von: Vector3, nach: Vector3):
		var t: Transform3D = h.grund[h.index_von(nm)].node.global_transform
		main._pose(t * (h.HAUS_POS + von), t * (h.HAUS_POS + nach), -0.1)
	main.shot_posen.append(["haus_regal", func():
		main.open_overlay("")
		main.day_time = 0.4
		main.prog["haus"] = {nm: {"st": 3, "holz": 50.0, "m": {"bett": 1, "ofen": 1, "andenken": 1, "tisch": 1, "teppich": 1}}}
		main.prog["museum"] = {"stuecke": [], "funde": ["saege", "schuh", "feder", "helm", "gebiss", "kuckuck", "kompass"]}
		await get_tree().create_timer(1.2).timeout
		var n: Node3D = h.grund[h.index_von(nm)].moebel["andenken"]
		schau.call(n.position + Vector3(0.5, 0.1, 2.0), n.position + Vector3(0, 1.3, 0))
		await get_tree().create_timer(0.8).timeout])
	for st in [3, 2, 1]:
		main.shot_posen.append(["haus_bett%d" % st, func():
			fk.schlafplatz.aufstehen()
			main.prog["haus"] = {nm: {"st": st, "holz": 50.0, "m": {"bett": 1}}}
			await get_tree().create_timer(2.5).timeout
			fk.schlafplatz.ms.clear()
			fk.schlafplatz.ruhig_s = -60.0
			if main._player(1).has_meta("heim"):
				main._player(1).remove_meta("heim")
			fk.schlafplatz.req_bett(true)
			await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["haus_morgen", func():
		fk.schlafplatz.aufstehen()
		main.prog["haus"] = {nm: {"st": 3, "holz": 50.0, "m": {"bett": 1}}}
		main.prog["hausgast"] = {nm: {"tag": 99, "wer": "", "mit": [], "dank": "Frieda"}}
		await get_tree().create_timer(1.6).timeout
		schau.call(Vector3(-0.7, 0.1, -4.8), Vector3(0.2, 0.2, -2.9))])
	main.shot_posen.append(["haus_zwerg", func():
		main.prog["hausgast"] = {}
		main.prog["haus"] = {nm: {"st": 2, "holz": 50.0, "m": {"bett": 1}}}
		await get_tree().create_timer(1.6).timeout
		schau.call(Vector3(-0.7, 0.1, -4.4), Vector3(0.2, 0.2, -2.6))])
