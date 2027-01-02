extends "res://zielmodul.gd"
## Update 168 Zeitkapsel (ab Zone 4): jeder vergräbt eine Sache und einen Zettel an sich selbst. Nach zehn Spieltagen wackelt der Hügel,
## die Truhe springt aus der Erde, und ein Fenster zeigt den Zettel und wie es damals war. Die Sache kommt zurück, dazu zwei Bananen.
## Daten: main.prog.zeitkapsel {Name: {i: Hügel 0..5, item, text, tag, zone, baeume}}

const AB_ZONE := 4
const RINGE := [16.0, 19.0, 23.0, 28.0, 33.0, 38.0, 44.0, 50.0, 56.0]
const TAGE := 10
const HUEGEL := 6
const TEXT_MAX := 80
const LOHN := ["banane", 2]
const SCHILD := Vector3(0, 0, 0.85)

var wahl_i := 0
var text := ""
var fund := {}               # gerade ausgegraben, für das Fenster
var huegel: Array = []       # {n: Knoten, z: Zettel, wer: Label}
var stand := ""
var acc := 0.0


func offen() -> bool:
	return fk.orte_alle or int(main.unlocked_zone) >= AB_ZONE or main.prog.get("fk_platz", {}).has("Zeitkapsel")


func tag() -> int:
	return int(main.draussen.klima.tage())


func st() -> Dictionary:
	var d = main.prog.get("zeitkapsel", {})
	return d if d is Dictionary else {}


func rest(nm: String) -> int:
	return maxi(0, TAGE - (tag() - int(st().get(nm, {}).get("tag", 0))))


func ort(i: int) -> Vector3:
	return Vector3(-1.2 + (i % 3) * 1.2, 0, -0.95 + (i / 3) * 0.95)


func bauen() -> void:
	PLATZ = AABB(Vector3(-2.0, 0.1, -1.6), Vector3(4.0, 2.2, 2.9))
	node = Node3D.new()
	node.name = "Zeitkapsel"
	main.add_child(node)
	for x in [-0.75, 0.75]:
		fk.rolle(node, 0.06, 1.5, SCHILD + Vector3(x, 0.75, 0.04), Color(0.4, 0.26, 0.14))
	fk.kiste(node, Vector3(1.8, 0.62, 0.07), SCHILD + Vector3(0, 1.3, 0), Color(0.5, 0.32, 0.17))
	fk.schild(node, "ZEITKAPSELN", SCHILD + Vector3(0, 1.4, -0.05), 44, Color(1, 0.9, 0.6))
	fk.schild(node, "In zehn Tagen wieder ausgraben", SCHILD + Vector3(0, 1.17, -0.05), 21, Color(1, 0.97, 0.88))
	var s: Node3D = fk.teil(node, "ecken", "Schaufel", SCHILD + Vector3(1.25, -0.12, -0.1), 0.3)
	s.rotation.z = 0.14
	fk.kollision(node, [[Vector3(1.8, 1.7, 0.2), SCHILD + Vector3(0, 0.85, 0.03)]])
	for i in HUEGEL:
		var n := Node3D.new()
		n.position = ort(i)
		node.add_child(n)
		var h: MeshInstance3D = fk.rolle(n, 0.42, 0.2, Vector3(0, 0.06, 0), Color(0.36, 0.23, 0.13), 9)
		(h.mesh as CylinderMesh).top_radius = 0.2
		fk.kiste(n, Vector3(0.05, 0.62, 0.05), Vector3(0, 0.4, 0.2), Color(0.45, 0.3, 0.17))
		fk.kiste(n, Vector3(0.62, 0.24, 0.04), Vector3(0, 0.66, 0.17), Color(0.62, 0.42, 0.22))
		huegel.append({"n": n, "wer": fk.schild(n, "", Vector3(0, 0.66, 0.14), 24, Color(1, 0.97, 0.88))})
		n.visible = false
	fk.verstecken(self)


func _process(delta: float) -> void:
	if node == null or main == null or not main.in_game or main.prog.is_empty():
		return
	if offen():
		fk.setzen(self, 17.3)
	if headless or not node.visible:
		return
	acc += delta
	if acc > 0.5:
		acc = 0.0
		_abgleich()
	if fk.nah(node, 30.0):
		var t := Time.get_ticks_msec() * 0.001
		for h in huegel:
			if h.n.visible:
				var reif: bool = h.get("reif", false)
				h.n.rotation.z = sin(t * 17.0) * 0.07 * maxf(0.0, sin(t * 1.6)) if reif else 0.0


func _abgleich() -> void:
	var __a := Time.get_ticks_usec()
	_x__abgleich()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zeitkapsel._abgleich"] = int(main.mt_log.get("  zeitkapsel._abgleich", 0)) + __k


func _x__abgleich() -> void:
	var soll := "%d %s" % [tag(), str(st())]
	if soll == stand:
		return
	stand = soll
	for h in huegel:
		h.n.visible = false
	for nm in st():
		var i := clampi(int(st()[nm].get("i", 0)), 0, HUEGEL - 1)
		huegel[i].n.visible = true
		huegel[i]["reif"] = rest(nm) == 0
		huegel[i].wer.text = main.SPRACHE.verdecken(str(nm)).left(10)
		huegel[i].wer.modulate = Color(1, 0.85, 0.3) if rest(nm) == 0 else Color(1, 0.97, 0.88)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_vergraben(item: String, zettel: String) -> void:
	if not multiplayer.is_server() or not node.visible:
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var d := daten("zeitkapsel")
	if d.has(nm) or not fk.steht_bei(s, node, 8.0):
		return
	var frei := range(HUEGEL).filter(func(i): return not d.values().any(func(k): return int(k.get("i", -1)) == i))
	if frei.is_empty():
		main._tell(s, "Hier ist gerade kein Platz mehr. Es sind schon sechs Kapseln vergraben.")
		return
	if not nehmen(s, item):
		return
	d[nm] = {"i": frei[0], "item": item, "text": zettel.strip_edges().strip_escapes().left(TEXT_MAX), "tag": tag(), "zone": int(main.unlocked_zone), "baeume": int(main.stats.get(nm, {}).get("baeume", 0))}
	main.sync_prog.rpc(main.prog)
	graben_fx.rpc(frei[0], false)
	main._tell(s, "Vergraben! In %d Spieltagen darfst du sie wieder ausgraben." % TAGE)


@rpc("any_peer", "call_local", "reliable")
func req_ausgraben() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var d := daten("zeitkapsel")
	if not d.has(nm) or rest(nm) > 0 or not fk.steht_bei(s, node, 8.0):
		return
	var k: Dictionary = d[nm]
	d.erase(nm)
	if main.ITEMS.has(str(k.item)):
		main._give(s, str(k.item), 1)
	main._give(s, LOHN[0], LOHN[1])
	k["jetzt"] = [tag(), int(main.unlocked_zone), int(main.stats.get(nm, {}).get("baeume", 0))]
	main.sync_prog.rpc(main.prog)
	graben_fx.rpc(int(k.i), true)
	zeigen.rpc_id(s, k)
	main._send_team(0, "%s hat eine alte Zeitkapsel ausgegraben!" % nm)


@rpc("authority", "call_local", "reliable")
func graben_fx(i: int, auf: bool) -> void:
	if headless or not node.visible or not fk.nah(node, 50.0):
		return
	var o: Vector3 = ort(clampi(i, 0, HUEGEL - 1))
	var tr_: Node3D = fk.teil(node, "ecken", "Truhe", o, 0.0, 0.6)
	var de: Node3D = fk.teil(tr_, "ecken", "TruheDeckel", main.glb_pos("res://models/ecken.glb", "TruheDeckel") - main.glb_pos("res://models/ecken.glb", "Truhe"))
	var sch: Node3D = fk.teil(node, "ecken", "Schaufel", o + Vector3(0.55, 0.3, 0.1))
	var tw := create_tween()
	tr_.position.y = -0.7 if auf else 0.9
	for k in 3:
		tw.tween_property(sch, "rotation:z", 0.7, 0.16)
		tw.tween_property(sch, "rotation:z", -0.1, 0.1)
		tw.tween_callback(func():
			main.chips(node.to_global(o + Vector3(0, 0.3, 0)), Color(0.4, 0.26, 0.14), 14)
			main.play_sfx("erde", node.to_global(o), -9.0, 0.7 + k * 0.1))
	if auf:
		tw.tween_property(tr_, "position:y", 0.5, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(tr_, "position:y", 0.12, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_property(de, "rotation:x", 1.5, 0.3)
		tw.tween_callback(func():
			main.play_sfx("funkeln", node.to_global(o))
			main.confetti_at(node.to_global(o + Vector3(0, 1.0, 0))))
		tw.tween_interval(3.0)
	else:
		tw.tween_property(tr_, "position:y", -0.6, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.chips(node.to_global(o + Vector3(0, 0.3, 0)), Color(0.4, 0.26, 0.14), 14)
		tr_.queue_free()
		sch.queue_free())


@rpc("authority", "call_local", "reliable")
func zeigen(k: Dictionary) -> void:
	fund = k
	if headless:
		return
	await get_tree().create_timer(1.9).timeout
	if main.in_game and main.overlay_kind == "":
		fk.oeffnen(self)


# ---------------------------------------------------------------- [E] und Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not node.visible or not fk.nah(node, 7.0):
		return []
	return ["kapsel"] if fk.schaut(node.to_global(Vector3(0, 0.8, 0.4)), 5.5, 0.8) else []


func prompt(_t: Array) -> String:
	var ich: String = main._pname(main._my_id())
	if not st().has(ich):
		return "[E] Zeitkapsel vergraben"
	return "[E] Zeitkapsel ausgraben!" if rest(ich) == 0 else "Deine Zeitkapsel liegt noch %d Spieltage hier." % rest(ich)


func use(_t: Array) -> void:
	var ich: String = main._pname(main._my_id())
	if not st().has(ich):
		fund = {}
		fk.oeffnen(self)
	elif rest(ich) == 0:
		req_ausgraben.rpc_id(1)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	if not fund.is_empty():
		_fill_fund(g, body)
		return
	kopf("ZEITKAPSEL", "Vergrab eine Sache mit einem Zettel an dich selbst.")
	var l := meine_sachen()
	if l.is_empty():
		g.kachel(body, "item_kokos", g.GOLD, "Dein Rucksack ist leer", "Such dir erst eine Sache, die du vergraben willst. Eine Banane reicht.", [], "card_off")
		return
	wahl_i = wrapi(wahl_i, 0, l.size())
	var item: String = l[wahl_i]
	g.kachel(body, "item_" + item if main.icon_tex("item_" + item) else "f_brief", g.GOLD, main.ITEMS[item].name, "Das kommt in die Truhe. In zehn Spieltagen bekommst du es zurück.", [])
	var v: VBoxContainer = g.blatt(body)
	if l.size() > 1:
		wahl(v, "Sache:", tr(main.ITEMS[item].name), func(d: int): wahl_i += d)
	textfeld(v, "Was willst du dir in zehn Tagen sagen?", text, TEXT_MAX, func(t: String): text = t)
	g.knopf(v, "Vergraben", true, func():
		req_vergraben.rpc_id(1, item, text)
		text = ""
		main.open_overlay("")).theme_type_variation = "LosKnopf"


func _fill_fund(g: Node, body: VBoxContainer) -> void:
	kopf("DEINE ZEITKAPSEL", "Das hast du vor %d Spieltagen vergraben." % (int(fund.jetzt[0]) - int(fund.tag)))
	var zettel := str(fund.get("text", ""))
	g.kachel(body, "f_brief", g.GOLD, "Auf dem Zettel steht:", g.roh(zettel) if zettel != "" else "Nichts. Du hast dir wohl selbst nicht getraut.", [], "card_max")
	var it := str(fund.item)
	if main.ITEMS.has(it):
		g.kachel(body, "item_" + it if main.icon_tex("item_" + it) else "f_brief", g.GOLD, main.ITEMS[it].name, "Du bekommst es zurück. Zwei Bananen haben die Affen dazugelegt.", [])
	var ra: GridContainer = g.raster(body)
	g.kachel(ra, "item_karte", Color(0.75, 0.7, 0.6), "Damals", tr("Zone %d, und du hattest %d Bäume gefällt.") % [int(fund.zone), int(fund.baeume)], [])
	g.kachel(ra, "item_karte", Color(0.6, 0.85, 0.5), "Heute", tr("Zone %d, und du hast %d Bäume gefällt.") % [int(fund.jetzt[1]), int(fund.jetzt[2])], [])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("zeitkapsel")
	var kl = main.prog.get("klima", {}).duplicate()
	var sicht := node.visible
	var npos := node.position
	var lp = main.local_player
	main.prog["zeitkapsel"] = {}
	main.prog["klima"] = {"tage": 20}
	node.visible = true
	node.position = main._flat(lp.global_position)
	var nm: String = main._pname(1)
	var n0 := int(main.inv.get(1, {}).get("kokos", 0))
	main._give(1, "kokos", 1)
	req_vergraben("quatsch", "x")
	if st().has(nm):
		f.append("zeitkapsel nimmt Unsinn")
	req_vergraben("kokos", "  Hallo\nich " + "x".repeat(200))
	req_vergraben("kokos", "zweimal")
	var k: Dictionary = st().get(nm, {})
	if int(main.inv[1].get("kokos", 0)) != n0 or str(k.get("text", "")).length() > TEXT_MAX or "\n" in str(k.get("text", "")) or rest(nm) != TAGE:
		f.append("zeitkapsel vergraben %s" % str(k))
	req_ausgraben()
	if not st().has(nm):
		f.append("zeitkapsel zu früh offen")
	main.prog["klima"] = {"tage": 20 + TAGE}
	req_ausgraben()
	if st().has(nm) or int(main.inv[1].get("kokos", 0)) != n0 + 1:
		f.append("zeitkapsel ausgraben")
	nehmen(1, "kokos")
	for i in LOHN[1]:
		nehmen(1, LOHN[0])
	fund = {}
	node.visible = sicht
	node.position = npos
	main.prog["klima"] = kl
	if alt == null:
		main.prog.erase("zeitkapsel")
	else:
		main.prog["zeitkapsel"] = alt
	return f


func posen() -> void:
	var hin := func():
		main.day_time = 0.45
		node.position = Vector3.ZERO
		node.visible = false
		fk.platz(node, PLATZ, RINGE, true, Vector3.INF, true)
		node.visible = true
		main.prog["zeitkapsel"] = {}
		for i in 4:
			main.prog.zeitkapsel[["Adrian", "Tom", "Lea", "Mia"][i]] = {"i": i, "item": "kokos", "text": "", "tag": tag() - i * 5, "zone": 4, "baeume": 210}
		_abgleich()
		main._pose(node.to_global(Vector3(0.6, 0.1, -4.4)), node.to_global(Vector3(0, 0.8, 0)), 0.0)
	main.shot_posen.append(["zeitkapsel", hin])
	main.shot_posen.append(["zeitkapsel_auf", func():
		hin.call()
		graben_fx(1, true)
		await get_tree().create_timer(2.1).timeout])
	main.shot_posen.append(["zeitkapsel_fenster", func():
		hin.call()
		fund = {"item": "kokos", "text": "Lieber ich von später, hast du jetzt endlich die große Säge?", "tag": 12, "zone": 4, "baeume": 210, "jetzt": [22, 6, 734]}
		fk.zeig_fenster(self)])
	main.shot_posen.append(["zeitkapsel_neu", func():
		hin.call()
		fund = {}
		main.my_inv["kokos"] = 2
		fk.zeig_fenster(self)])
