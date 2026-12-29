extends Node
## Update 214 Schenken (Kind von team.gd): beim Freund stehen, [E], "Etwas schenken", Sache antippen. Sie fliegt gleich hinüber.
## Alles aus dem Rucksack geht, auch Möbel, dazu das Holz vom Rücken. Geld ist ein gemeinsamer Topf und braucht kein Schenken.
## Steht der Freund weit weg, liegt das Geschenk verpackt unter dem Geschenke-Baum (freunde.wrap). Der Host rechnet:
## Was beim einen weggeht, kommt beim anderen an, was nicht mehr hineinpasst, bleibt beim Schenker.

const NAH := 8.0
const MAX_STUECK := 999        # mehr von einer Sache trägt niemand (main._give)

var main: Node
var fk: Node
var team: Node
var headless := DisplayServer.get_name() == "headless"
var freund := 0
var stand := ""


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_schenken(to: int, item: String, n: int) -> void:
	if multiplayer.is_server():
		schenken(main._sender(), to, item, n)


## Gibt zurück, wie viel den Besitzer gewechselt hat
func schenken(s: int, to: int, item: String, n: int) -> int:
	var a = main._player(s)
	var b = main._player(to)
	if a == null or b == null or s == to or not b.bekannt() or n < 1:
		return 0
	var nah: bool = a.global_position.distance_to(b.global_position) < NAH
	if item == "holz":
		return _holz(s, to, n) if nah else 0
	var hat := int(main.inv.get(s, {}).get(item, 0))
	if not main.ITEMS.has(item) or hat < 1:
		return 0
	n = mini(n, hat)
	if nah:
		n = mini(n, MAX_STUECK - int(main.inv.get(to, {}).get(item, 0)))
		if n < 1:
			main._tell(s, "%s hat davon schon so viel, mehr passt nicht hinein." % main._pname(to))
			return 0
	elif not main.freunde.wrap(s, to, item, n):
		main._tell(s, "Unter dem Geschenke-Baum ist kein Platz mehr. Packt erst etwas aus.")
		return 0
	main.inv[s][item] = hat - n
	main._send_inv(s)
	if nah:
		main._give(to, item, n)
		main._stat(s, "geschenke", 1)
		_sagen(s, to, "%d x %s" % [n, main.sache(item, n)])
		schenk_fx.rpc(s, to, item)
	else:
		main._tell(s, "Dein Geschenk für %s liegt verpackt unter dem Geschenke-Baum." % main._pname(to))
	return n


func _holz(s: int, to: int, n: int) -> int:
	var meins: Array = main.carry_list.get(s, [])
	var seins: Array = main.carry_list.get(to, [])
	n = mini(n, mini(meins.size(), main.bag_cap(to) - seins.size()))
	if n < 1:
		main._tell(s, "Du trägst kein Holz." if meins.is_empty() else "%s kann nicht mehr Holz tragen." % main._pname(to))
		return 0
	var rest := meins.size() - n
	main._set_carry_list(to, seins + meins.slice(rest))
	main._set_carry_list(s, meins.slice(0, rest))
	main._stat(s, "geschenke", 1)
	_sagen(s, to, "%d x Holz" % n)
	schenk_fx.rpc(s, to, "holz")
	return n


func _sagen(s: int, to: int, was: String) -> void:
	main._tell(to, "%s schenkt dir %s!" % [main._pname(s), was])
	main._tell(s, "Du schenkst %s %s." % [main._pname(to), was])


# ---------------------------------------------------------------- Alle

## Ein Päckchen fliegt im Bogen hinüber, beide freuen sich
@rpc("authority", "call_local", "reliable")
func schenk_fx(s: int, to: int, item: String) -> void:
	var a = main._player(s)
	var b = main._player(to)
	if headless or a == null or b == null:
		return
	team.quatsch.tun[s] = {"art": "wurf", "t": 0.0, "dauer": 0.5}
	var n := Node3D.new()
	main.add_child(n)
	fk.teil(n, "freunde", "Paket", Vector3.ZERO)
	fk.teil(n, "freunde", "PaketDeckel", Vector3(0, 0.42, 0))
	n.scale = Vector3.ONE * 0.7
	var von: Vector3 = a.global_position + Vector3(0, 1.4, 0)
	n.global_position = von
	main.play_sfx("wusch", von, -8.0, 1.3)
	var tw := n.create_tween()
	tw.tween_method(func(f: float):
		if is_instance_valid(b):
			n.global_position = von.lerp(b.global_position + Vector3(0, 1.1, 0), f) + Vector3(0, sin(f * PI) * 0.9, 0)
			n.rotation.y = f * 5.0, 0.0, 1.0, 0.5)
	tw.tween_callback(func():
		main.chips(n.global_position, Color(1, 0.4, 0.5), 14)
		main.play_sfx("klingel", n.global_position, -4.0)
		main.float_text(n.global_position + Vector3(0, 1.3, 0), "Holz" if item == "holz" else main.ITEMS[item].name, Color(1, 0.9, 0.4), 56)
		n.queue_free())


# ---------------------------------------------------------------- Fenster

## Vom Knopf im Freundes-Fenster (nah) oder im Team-Fenster [T] (auch von weit weg)
func auf(pid: int) -> void:
	freund = pid
	var p = main._player(pid)
	if p:
		team.zeig("schenken", p.global_position)


func _stand() -> String:
	return "%s %s" % [main.my_inv, main.carry.get(main._my_id(), 0)]


func _process(_delta: float) -> void:
	if main.overlay_kind == "fk_" + str(team.name) and team.ansicht == "schenken" and stand != _stand():
		main._fill_overlay()


func fuellen() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var p = main._player(freund)
	stand = _stand()
	main.overlay_title.text = "SCHENKEN"
	if p == null or main.local_player == null:
		g.hinweis(body, "Dein Freund ist gerade nicht da.")
		return
	var nah: bool = main.local_player.global_position.distance_to(p.global_position) < NAH
	g.hinweis(body, (tr("Tipp etwas an, dann bekommt %s es sofort.") if nah else tr("%s ist weit weg. Dein Geschenk wartet unter dem Geschenke-Baum im Camp.")) % g.roh(p.player_name))
	var r: GridContainer = g.raster(body)
	var holz := int(main.carry.get(main._my_id(), 0))
	if nah and holz > 0:
		_kachel(r, "st_holzlager", "Holz vom Rücken", "holz", holz)
	var sachen: Array = main.my_inv.keys().filter(func(k): return int(main.my_inv[k]) > 0 and main.ITEMS.has(k))
	sachen.sort_custom(func(x, y): return tr(main.ITEMS[x].name) < tr(main.ITEMS[y].name))
	for k in sachen:
		_kachel(r, "item_" + k if main.icon_tex("item_" + k) else "auftrag", main.ITEMS[k].name, k, int(main.my_inv[k]))
	if r.get_child_count() == 0:
		g.kachel(body, "st_rucksack", g.GOLD, "Dein Rucksack ist leer", "Sobald du etwas dabei hast, kannst du es hier verschenken.", [], "card_off")
	g.hinweis(body, "Geld gehört immer euch allen zusammen. Das müsst ihr nicht verschenken.")


func _kachel(r: Node, bild: String, titel: String, item: String, n: int) -> void:
	var los := func(z: int) -> Callable:
		return func(): req_schenken.rpc_id(1, freund, item, z)
	var kn := [["1 schenken", true, los.call(1)]]
	if n > 1:
		kn.append(["Alles schenken", true, los.call(n)])
	main.guistil.kachel(r, bild, main.guistil.GOLD, titel, "Du hast %d." % n, kn)


# ---------------------------------------------------------------- Prüfen (b: zweite Figur neben 1)

func selbsttest(b: Node3D) -> Array:
	var f := []
	var id: int = b.peer_id
	var lp: Node3D = main.local_player
	var alt := [main.inv.get(1, {}).duplicate(), main.carry_list.get(1, []).duplicate(), main.prog.get("geschenke", []).duplicate(true)]
	b.set_meta("drin", true)
	b.roh_name = "Testfreund"
	b.global_position = lp.global_position + Vector3(1.5, 0, 0)
	main.inv[1] = {"stuhl": 5}
	main.inv[id] = {"stuhl": MAX_STUECK - 3}
	if schenken(1, id, "stuhl", 1) != 1 or schenken(1, id, "stuhl", 99) != 2 or schenken(1, id, "stuhl", 1) != 0 or main.inv[1].stuhl != 2 or main.inv[id].stuhl != MAX_STUECK:
		f.append("schenken: Stühle %s %s" % [main.inv[1], main.inv[id]])
	if schenken(1, 1, "stuhl", 1) + schenken(1, id, "stuhl", -4) + schenken(1, id, "quatsch", 1) + schenken(1, id, "melone", 1) + schenken(1, 99, "stuhl", 1) != 0:
		f.append("schenken: Ungültiges geht durch")
	main._set_carry_list(1, [[1, 5.0], [2, 7.0, 2], [3, 9.0]])
	var platz: int = main.bag_cap(id)
	main._set_carry_list(id, range(platz - 2).map(func(_i): return [1, 1.0]))
	if schenken(1, id, "holz", 9) != 2 or main.carry_list[1] != [[1, 5.0]] or main.carry_list[id].slice(-2) != [[2, 7.0, 2], [3, 9.0]] or schenken(1, id, "holz", 1) != 0:
		f.append("schenken: Holz %s" % [main.carry_list[1]])
	b.global_position = lp.global_position + Vector3(60, 0, 0)
	main.prog["geschenke"] = []
	if schenken(1, id, "holz", 1) != 0 or schenken(1, id, "stuhl", 2) != 2 or main.inv[1].stuhl != 0 or main.prog.geschenke != [{"to": "Testfreund", "from": main._pname(1), "item": "stuhl", "n": 2}]:
		f.append("schenken: von weitem %s" % [main.prog.geschenke])
	main.inv[1] = {"stuhl": 1}
	main.prog["geschenke"] = range(main.freunde.WARTEN_MAX).map(func(_i): return {"to": "x", "from": "y", "item": "harz", "n": 1})
	if schenken(1, id, "stuhl", 1) != 0 or main.inv[1].stuhl != 1:
		f.append("schenken: voller Baum schluckt das Geschenk")
	main._set_carry_list(id, [])
	main.carry_list.erase(id)
	main.inv.erase(id)
	main.inv[1] = alt[0]
	main._send_inv(1)
	main._set_carry_list(1, alt[1])
	main.prog["geschenke"] = alt[2]
	main._stat(1, "geschenke", -4)
	return f
