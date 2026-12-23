extends Node
## Update 115 Holz als Baumaterial: Holzbauten ([B]: Bank, Zaun, Ausguck/Hochsitz, Brücke, Treppe, Steg, Plattform ...)
## stehen nicht mehr sofort da. Wo man sie hinsetzt, entsteht eine Baustelle: Gerüst, Bau-Schild und der Bauplan
## als grüner Geist. Spieler bringen eigene Stämme im Rucksack und bauen sie mit [E] ein (sonst nimmt man Holz aus
## dem Holzlager): der Hammer klopft, die Stämme fliegen ins Gerüst, das echte Teil wächst Brett für Brett hoch.
## Fertig = normales Bauteil (main.add_piece). Daten: prog.w6.bau {id: [typ, x, y, z, rot, drin]}.

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const HOLZBAU := ["Bank", "Zaun", "Ausguck", "Bruecke", "Treppe", "Steg", "Plattform", "Leiter", "Tisch", "Stuhl", "Baumhaus-Etage", "Haengematte"]
const PRO_E := 2             # so viele Stämme pro [E]

var stellen := {}           # id -> {node, geist, echt, schild, typ, drin, need}
var sig := ""
var acc := 0.0
var cd := {}                # Host: peer -> ms
var next_id := 1
var sofort := false         # Selbsttest der alten Bau-Sachen: ohne Baustelle


func typ_ok(typ: int) -> bool:
	return typ >= 0 and typ < main.PIECES.size() and str(main.PIECES[typ].name) in HOLZBAU


## aus main.req_place (Host): Holzbau wird zur Baustelle. true = erledigt (main baut nicht sofort)
func baustelle(s: int, typ: int, pos: Vector3, rot: float) -> bool:
	if sofort or not typ_ok(typ):
		return false
	var dd: Dictionary = w.d()
	var b: Dictionary = dd.get("bau", {})
	if b.size() >= 12:
		main._tell(s, "Es gibt schon 12 Baustellen. Baut erst ein paar fertig!")
		return true
	var id := int(dd.get("bau_next", 1))
	dd["bau_next"] = id + 1
	b[str(id)] = [typ, roundf(pos.x * 2.0) / 2.0, clampf(snappedf(pos.y, 0.05), 0.0, 40.0), roundf(pos.z * 2.0) / 2.0, snappedf(rot, PI / 4.0), 0]
	dd["bau"] = b
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Baustelle für %s! Bring %d Stämme im Rucksack und bau sie mit [E] ein." % [main.PIECES[typ].name, int(main.PIECES[typ].cost)])
	return true


@rpc("any_peer", "call_local", "reliable")
func req_bauen(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var b: Dictionary = w.d().get("bau", {})
	if not b.has(str(id)):
		return
	var e: Array = b[str(id)]
	var typ := int(e[0])
	var pos := Vector3(float(e[1]), float(e[2]), float(e[3]))
	var pl = main._player(s)
	if pl == null or main._flat(pl.global_position).distance_to(main._flat(pos)) > float(main.PIECES[typ].r) + 4.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(cd.get(s, 0)) < 350:
		return
	cd[s] = now
	var need := int(main.PIECES[typ].cost)
	var n := mini(PRO_E, need - int(e[5]))
	var aus_rucksack := 0
	var lst: Array = main.carry_list.get(s, [])
	while aus_rucksack < n and not lst.is_empty():
		lst.pop_back()
		aus_rucksack += 1
	if aus_rucksack > 0:
		main._set_carry_list(s, lst)
	var aus_lager := mini(n - aus_rucksack, main.wood_store)
	main.wood_store -= aus_lager
	var rein := aus_rucksack + aus_lager
	if rein <= 0:
		main._tell(s, "Kein Holz! Hack Stämme in den Rucksack oder füll das Holzlager.")
		return
	e[5] = int(e[5]) + rein
	hammer_fx.rpc(id, s, rein, aus_rucksack > 0)
	if int(e[5]) >= need:
		b.erase(str(id))
		main.add_piece.rpc(main.next_piece, typ, pos, float(e[4]))
		main.next_piece += 1
		main._send_team(0, "%s ist fertig gebaut! (%s hat den letzten Stamm eingebaut)" % [main.PIECES[typ].name, main._pname(s)])
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "")


## Baustelle wieder abbauen (Host): das eingebaute Holz geht ins Holzlager
@rpc("any_peer", "call_local", "reliable")
func req_abbauen(id: int) -> void:
	if not multiplayer.is_server():
		return
	var b: Dictionary = w.d().get("bau", {})
	if not b.has(str(id)):
		return
	main.wood_store += int(b[str(id)][5])
	b.erase(str(id))
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "")


@rpc("authority", "call_local", "reliable")
func hammer_fx(id: int, peer: int, n: int, rucksack: bool) -> void:
	var st: Dictionary = stellen.get(id, {})
	if headless or st.is_empty():
		return
	var ziel: Vector3 = (st.node as Node3D).global_position + Vector3(0, 1.0, 0)
	var pl = main._player(peer)
	var von: Vector3 = pl.global_position + Vector3(0, 1.4, 0) if pl and rucksack else main.station_pos.get("truhe", ziel) + Vector3(0, 2.0, 0)
	for i in n:  # Stämme fliegen ins Gerüst
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		main.add_child(l)
		l.global_position = von
		l.rotation = Vector3(0, randf() * TAU, PI / 2)
		var mitte: Vector3 = (von + ziel) * 0.5 + Vector3(0, 2.5, 0)
		var tw := l.create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_method(func(t: float):
			l.global_position = von.lerp(mitte, t).lerp(mitte.lerp(ziel, t), t)
			l.rotation.y += 0.2, 0.0, 1.0, 0.6)
		tw.tween_callback(l.queue_free)
	var hm := MeshInstance3D.new()  # Hammer klopft dreimal
	hm.mesh = main.glb_mesh(w.GLB, "Bauhammer")
	hm.scale = Vector3.ONE * 2.0
	main.add_child(hm)
	hm.global_position = ziel + Vector3(0.4, 0.4, 0)
	var ht := hm.create_tween()
	for k in 3:
		ht.tween_property(hm, "rotation:z", 1.0, 0.1)
		ht.tween_property(hm, "rotation:z", -0.2, 0.08)
		ht.tween_callback(func():
			main.play_sfx("hammer", ziel, -11.0, randf_range(0.9, 1.15))
			main.chips(ziel, Color(0.78, 0.58, 0.34), 6))
	ht.tween_callback(hm.queue_free)


# ================================================================ Anzeige (alle)

func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	acc += delta
	if acc < 0.4:
		return
	acc = 0.0
	var b: Dictionary = main.prog.get("w6", {}).get("bau", {})
	var s := str(b)
	if s == sig:
		return
	sig = s
	for id in stellen.keys():
		if not b.has(str(id)):
			_weg(id)
	for k in b:
		var e: Array = b[k]
		var id := int(k)
		if not stellen.has(id):
			_neu(id, e)
		var st: Dictionary = stellen[id]
		var need := int(main.PIECES[int(e[0])].cost)
		var anteil := clampf(float(e[5]) / float(need), 0.0, 1.0)
		st.drin = int(e[5])
		(st.echt as Node3D).scale = Vector3(1.0, maxf(0.02, anteil), 1.0)  # wächst von unten hoch
		(st.echt as Node3D).visible = anteil > 0.0
		(st.schild as Label3D).text = "%s\n%d / %d Stämme" % [main.PIECES[int(e[0])].name, int(e[5]), need]


func _neu(id: int, e: Array) -> void:
	var typ := int(e[0])
	var pos := Vector3(float(e[1]), float(e[2]), float(e[3]))
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = float(e[4])
	main.add_child(n)
	var geist: Node3D = main._new_piece_node(typ, Vector3.ZERO, 0.0, false)
	geist.position = Vector3.ZERO
	n.add_child(geist)
	for mi in geist.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).material_override = main._ghost_mat(true)
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var echt: Node3D = main._new_piece_node(typ, Vector3.ZERO, 0.0, false)
	echt.position = Vector3.ZERO
	n.add_child(echt)
	var r: float = float(main.PIECES[typ].r)
	var g = w.modell("Geruest", n)
	g.scale = Vector3(r * 1.7, 1.6, r * 1.7)
	var sch = w.modell("Bauschild", n, Vector3(r + 0.6, 0, -r - 0.3))
	var l := Label3D.new()
	l.font = main.font_bold
	l.font_size = 26
	l.pixel_size = 0.004
	l.outline_size = 6
	l.position = Vector3(0, 1.75, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sch.add_child(l)
	stellen[id] = {"node": n, "geist": geist, "echt": echt, "schild": l, "typ": typ, "drin": 0, "need": int(main.PIECES[typ].cost)}
	main.chips(pos + Vector3(0, 1, 0), Color(0.75, 0.55, 0.3), 10)


func _weg(id: int) -> void:
	var st: Dictionary = stellen.get(id, {})
	stellen.erase(id)
	if st.get("node") and is_instance_valid(st.node):
		st.node.queue_free()


func _naechste(pos: Vector3) -> int:
	var best := -1
	var bd := 99.0
	for id in stellen:
		var st: Dictionary = stellen[id]
		var dd: float = main._flat(pos).distance_to(main._flat((st.node as Node3D).global_position)) - float(main.PIECES[int(st.typ)].r)
		if dd < 2.6 and dd < bd:
			bd = dd
			best = id
	return best


func target(pos: Vector3) -> Array:
	if main.build_mode:
		return []
	var id := _naechste(pos)
	return [] if id < 0 or not w.schaut((stellen[id].node as Node3D).global_position + Vector3(0, 1.0, 0), 20.0, 0.75) else ["w6", "bau", id]


func prompt(t: Array) -> String:
	var st: Dictionary = stellen.get(int(t[2]), {})
	if st.is_empty():
		return ""
	var nm: String = main.PIECES[int(st.typ)].name
	var c: int = int(main.carry.get(main._my_id(), 0))
	if c > 0:
		return "[E] %d Stämme aus deinem Rucksack einbauen  (%s: %d / %d)" % [mini(c, PRO_E), nm, int(st.drin), int(st.need)]
	if main.wood_store > 0:
		return "[E] Holz aus dem Holzlager einbauen  (%s: %d / %d)" % [nm, int(st.drin), int(st.need)]
	return "%s braucht noch %d Stämme: hack Bäume, dann hierher" % [nm, int(st.need) - int(st.drin)]


func use(t: Array) -> void:
	req_bauen.rpc_id(1, int(t[2]))


func blick() -> Array:
	var lp = main.local_player
	if lp == null or stellen.is_empty():
		return []
	for id in stellen:
		var st: Dictionary = stellen[id]
		var wp: Vector3 = (st.node as Node3D).global_position + Vector3(0, 1.2, 0)
		if w.schaut(wp, 10.0, 0.9):
			var s := "[b]Baustelle: %s[/b]\n[b]%d / %d[/b] Stämme eingebaut" % [main.PIECES[int(st.typ)].name, int(st.drin), int(st.need)]
			s += "\nStämme im Rucksack herbringen, [E]: Brett für Brett wächst es hoch.\nOhne Rucksack-Holz nimmt [E] Holz aus dem Holzlager."
			s += "\n[color=#6b4a1e]Abbauen: im Bau-Modus [B] mit Rechtsklick (Holz geht ins Lager)[/color]"
			return [wp + Vector3(0, 0.6, 0), main.icon_tex("st_werkbank"), s]
	return []


## Bau-Modus: Rechtsklick auf eine Baustelle baut sie ab (aus main, wenn kein Bauteil getroffen)
func abbauen_bei(pos: Vector3) -> bool:
	var id := -1
	for k in stellen:
		if main._flat(pos).distance_to(main._flat((stellen[k].node as Node3D).global_position)) < float(main.PIECES[int(stellen[k].typ)].r) + 0.8:
			id = k
	if id < 0:
		return false
	req_abbauen.rpc_id(1, id)
	return true


func selbsttest(fails: Array) -> void:
	var typ := -1
	for i in main.PIECES.size():
		if main.PIECES[i].name == "Bank":
			typ = i
	if typ < 0 or not typ_ok(typ):
		fails.append("bau-typ")
		return
	var alt = w.d().duplicate(true)
	var ws: int = main.wood_store
	var np: int = main.pieces.size()
	var pos: Vector3 = main._player(1).global_position
	sofort = false
	baustelle(1, typ, pos, 0.0)
	sofort = true
	var b: Dictionary = w.d().get("bau", {})
	if b.is_empty():
		fails.append("bau-stelle")
		return
	var id := int(b.keys().back())
	main.wood_store = 100
	var pid: int = main.next_piece
	for k in 10:
		cd.erase(1)
		req_bauen(id)
	if b.has(str(id)) or main.pieces.size() != np + 1 or main.wood_store != 100 - int(main.PIECES[typ].cost):
		fails.append("bau-fertig %s %d %d" % [str(b.has(str(id))), main.pieces.size(), main.wood_store])
	else:
		if main.pieces.has(pid):
			main.remove_piece.rpc(pid)
		else:
			fails.append("bau-piece-id")
	main.wood_store = ws
	main.prog["w6"] = alt
