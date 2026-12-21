extends Node
## Update 72: Waechter & Expedition. Ab Zone 3 bewacht ein uralter Waechter-Baum den Weg in die naechste Zone:
## erst wenn er faellt, kann man die Zone kaufen. Er wehrt sich (Wurzelwelle, Nuesse wie der Mega-Baum).
## Nach 5 Waechtern oeffnet sich im Camp das Expeditions-Tor ins Nebeltal: 6 Nebelholz-Baeume + Schatztruhe, 8 Minuten.

var main: Node
var headless := false

const GLB := "res://models/waechter.glb"  # art/waechter.py
const AB_ZONE := 3              # Zone 2 bleibt frei (Tutorial)
const ATTACK_S := 11.0
const TOR_POS := Vector3(-40, 0, 226)  # eigene kleine Lichtung nordwestlich vom Camp
const EXP_POS := Vector3(-3000, 0, 0)   # weit weg von der Karte, eigener Boden
const EXP_R := 70.0
const EXP_SEK := 480.0
const EXP_N := 6
const EXP_NOETIG := 5           # so viele Waechter muessen gefallen sein
const STEIN_POS := Vector3(-44, 0, 232)

var atk_acc := 0.0
var atk_n := 0
var spawn_acc := 0.0
var exp_ende := 0.0             # Host + Clients: wann die Expedition endet (0 = keine)
var truhe_auf := false
var tor_nebel: MeshInstance3D
var steine: Array = []
var truhe: Node3D
var hud: Label


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	_boden()
	if headless:
		return
	var tor := MeshInstance3D.new()
	tor.mesh = main.glb_mesh(GLB, "ExpTor")
	tor.position = TOR_POS
	tor.rotation.y = PI  # schaut zum Camp
	main.add_child(tor)
	tor_nebel = MeshInstance3D.new()
	tor_nebel.mesh = main.glb_mesh(GLB, "ExpNebel")
	tor_nebel.position = TOR_POS
	tor_nebel.rotation.y = PI
	tor_nebel.visible = false
	main.add_child(tor_nebel)
	_nebeltal()


func _now() -> float:
	return Time.get_unix_time_from_system()


func anzahl() -> int:
	return maxi(0, mini(int(main.prog.get("waechter", main.unlocked_zone)), main.MAX_ZONE) - AB_ZONE + 1)


func clear_spots() -> Array:
	return [[TOR_POS + Vector3(-1, 0, 3), 10.0]]


## Darf Zone nz gekauft werden? Sonst steht noch ihr Waechter.
func blockiert(nz: int) -> bool:
	return nz >= AB_ZONE and int(main.prog.get("waechter", main.unlocked_zone)) < nz


func waechter_pos(nz: int) -> Vector3:
	return main._at_q(-PI / 2.0, main.ZR[nz - 1] - 14.0) + Vector3(-15, 0, 0)  # neben dem Laternen-Weg


func _waechter_id() -> int:
	for id in main.specials:
		if main.specials[id].type == "waechter":
			return id
	return -1


func _nebel_rest() -> int:
	var n := 0
	for id in main.specials:
		n += 1 if main.specials[id].type == "nebel" else 0
	return n


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_host_tick(delta)
	if not headless:
		_vis()


func _host_tick(delta: float) -> void:
	spawn_acc -= delta
	if spawn_acc <= 0.0:
		spawn_acc = 4.0
		var nz: int = main.unlocked_zone + 1
		if nz <= main.MAX_ZONE and blockiert(nz) and _waechter_id() < 0:
			main._spawn_random_special("waechter", waechter_pos(nz))
	_angriff(delta)
	if exp_ende > 0.0 and _now() >= exp_ende:
		_exp_schluss(false)


func _angriff(delta: float) -> void:
	var id := _waechter_id()
	if id < 0:
		return
	var s: Dictionary = main.specials[id]
	if float(s.hp) <= 0.0 or Time.get_ticks_msec() - int(s.get("last", 0)) > 4000:
		atk_acc = 0.0
		return
	atk_acc += delta
	if atk_acc < ATTACK_S:
		return
	atk_acc = 0.0
	atk_n += 1
	var spots := []
	if atk_n % 2 == 0:
		for p in main.players_node.get_children():
			var fp: Vector3 = main._flat(p.global_position)
			if fp.distance_to(main._flat(s.pos)) < float(s.r) + 20.0:
				spots.append(fp + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
		for k in 3:
			spots.append(main._around(s.pos, float(s.r) + randf_range(3.0, 12.0)))
	angriff.rpc(id, "welle" if atk_n % 2 == 1 else "nuss", spots)


@rpc("authority", "call_local", "reliable")
func angriff(id: int, kind: String, spots: Array) -> void:
	if headless or not main.specials.has(id):
		return
	var s: Dictionary = main.specials[id]
	main.play_sfx("creak", s.pos + Vector3(0, 4, 0), 3.0, 0.5)
	if kind == "welle":
		if main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(s.pos)) < 40.0:
			main.notify_local("Der Wächter wehrt sich: WURZELWELLE! Spring drüber!")
		main.finale._start_welle(s)
	else:
		for p in spots:
			main.finale._drop_nuss(p)


## Aus main.req_chop_special: der Waechter ist gefallen
func on_fell(s: Dictionary, who: String) -> void:
	var z: int = int(s.zone)
	var nz: int = mini(z + 1, main.MAX_ZONE)
	main.prog["waechter"] = maxi(int(main.prog.get("waechter", main.unlocked_zone)), nz)
	var g: float = main.zone_value(z) * 60.0 * main.mill_mult()
	main.money += g
	for k in 20:
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 3.0), "holz", main.zone_value(z) * 3.0, z)
	for k in 2:
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "harz", 0)
	main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "juwel", 0)
	main.book_add("waechter")
	var txt := "Der WAECHTER von Zone %d ist gefallen! Letzter Schlag: %s. +%s Geld, der Weg ist frei!" % [nz, who, main.fmt(g)]
	if anzahl() == EXP_NOETIG:
		txt += "  Das EXPEDITIONS-TOR im Camp leuchtet!"
	main._send_team(0, txt)


## Aus main.req_chop_special: ein Nebelholz-Baum im Nebeltal
func on_nebel(s: Dictionary, who: String) -> void:
	var z: int = main.unlocked_zone
	for k in 10:
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "holz", main.zone_value(z) * 12.0, z)
	main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "harz", 0)
	var rest := _nebel_rest()
	main._send_team(0, "%s fällt ein NEBELHOLZ! Noch %d. %s" % [who, rest, "Die Truhe in der Mitte ist offen!" if rest == 0 else ""])
	if rest == 0:
		exp_stand.rpc(exp_ende, true)


# ---------------------------------------------------------------- Expedition

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	if pp.distance_to(Vector2(TOR_POS.x, TOR_POS.z)) < 4.0:
		return ["waechter", "tor"]
	if exp_ende > 0.0 and pp.distance_to(Vector2(EXP_POS.x, EXP_POS.z)) < 3.0:
		return ["waechter", "truhe"]
	if pp.distance_to(Vector2(EXP_POS.x, EXP_POS.z + EXP_R - 4.0)) < 4.0:
		return ["waechter", "heim"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"tor":
			if anzahl() < EXP_NOETIG:
				return "Expeditions-Tor: noch zu. Fällt %d Wächter (%d/%d)" % [EXP_NOETIG, anzahl(), EXP_NOETIG]
			return "[E] Expedition ins Nebeltal starten (alle kommen mit)" if exp_ende <= 0.0 else "[E] Ins Nebeltal springen"
		"truhe":
			return "[E] Nebel-Truhe öffnen" if truhe_auf else "Nebel-Truhe: erst alle Nebelholz-Bäume fällen"
		"heim":
			return "[E] Zurück ins Camp"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"tor":
			if anzahl() < EXP_NOETIG:
				return
			if exp_ende > 0.0:
				main.teleport_to(EXP_POS + Vector3(0, 1, EXP_R - 10.0))
			else:
				req_start.rpc_id(1)
		"truhe":
			if truhe_auf:
				req_truhe.rpc_id(1)
		"heim":
			main.teleport_to(TOR_POS + Vector3(0, 1, 5))


@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	if not multiplayer.is_server() or exp_ende > 0.0 or anzahl() < EXP_NOETIG:
		return
	var s: int = main._sender()
	var tag := int(_now() / 86400.0)
	var heute: int = int(main.prog.get("exp_heute", 0)) if int(main.prog.get("exp_tag", -1)) == tag else 0
	if heute >= 3:
		main._tell(s, "Das Nebeltal ruht. Heute waren schon 3 Expeditionen. Morgen wieder!")
		return
	main.prog["exp_heute"] = heute + 1
	main.prog["exp_tag"] = tag
	exp_ende = _now() + EXP_SEK
	var z: int = main.unlocked_zone
	var mx: float = main.zone_hp(z) * main.SIZE_HP[2] * 10.0 * (1.0 + 0.3 * (main.players_node.get_child_count() - 1))
	for k in EXP_N:
		var a := TAU * k / EXP_N + 0.3
		var p := EXP_POS + Vector3(cos(a), 0, sin(a)) * randf_range(26.0, 44.0)
		var id: int = main.next_special
		main.next_special += 1
		main.spawn_special.rpc(id, "nebel", 0, p, mx, mx)
	main.sync_prog.rpc(main.prog)
	exp_stand.rpc(exp_ende, false)
	main._send_team(0, "%s startet eine EXPEDITION ins Nebeltal! 8 Minuten: fällt alle 6 Nebelholz-Bäume und öffnet die Truhe!" % main._pname(s))


@rpc("authority", "call_local", "reliable")
func exp_stand(ende: float, auf: bool) -> void:
	var neu := exp_ende <= 0.0 and ende > 0.0
	if multiplayer.is_server():
		neu = ende > 0.0 and not auf
	exp_ende = ende
	truhe_auf = auf
	if neu and main.local_player:
		main.teleport_to(EXP_POS + Vector3(randf_range(-3, 3), 1, EXP_R - 10.0))
		main.play_sfx("fanfare")
	if ende <= 0.0 and main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(EXP_POS)) < EXP_R + 30.0:
		main.teleport_to(TOR_POS + Vector3(randf_range(-2, 2), 1, 5))


@rpc("any_peer", "call_local", "reliable")
func req_truhe() -> void:
	if not multiplayer.is_server() or not truhe_auf or exp_ende <= 0.0:
		return
	_exp_schluss(true)


func _exp_schluss(geschafft: bool) -> void:
	for id in main.specials.keys():
		if main.specials[id].type == "nebel":
			main.fell_special.rpc(id, Vector3.FORWARD)
	exp_ende = 0.0
	if geschafft:
		var g: float = main.zone_value(main.unlocked_zone) * 150.0 * main.mill_mult()
		main.money += g
		main.prog["expeditionen"] = int(main.prog.get("expeditionen", 0)) + 1
		for p in main.players_node.get_children():
			var pid := int(str(p.name)) if str(p.name).is_valid_int() else 1
			main._give(pid, "juwel", 2)
			main._give(pid, "gold", 1)
			main.beute.truhe(pid, p.global_position, 2)  # Update 115: jede Nebel-Truhe gibt jedem eine Axt (ab Selten)
		main.book_add("expedition")
		main._send_team(0, "EXPEDITION GESCHAFFT! Die Nebel-Truhe: %s Geld, 2 Juwelen, eine Goldene Frucht und eine seltene Axt für jeden!" % main.fmt(g))
	else:
		main._send_team(0, "Der Nebel wird zu dicht... zurück ins Camp. Nächstes Mal schneller!")
	exp_stand.rpc(0.0, false)


# ---------------------------------------------------------------- Bilder

func _boden() -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(EXP_R * 2.4, 2.0, EXP_R * 2.4)
	cs.shape = bs
	cs.position = EXP_POS + Vector3(0, -1, 0)
	b.add_child(cs)
	main.add_child.call_deferred(b)


func _nebeltal() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(EXP_R * 2.4, EXP_R * 2.4)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.16, 0.24, 0.3)
	g.material_override = gm
	g.position = EXP_POS
	main.add_child(g)
	var pilz: Mesh = main.glb_mesh(GLB, "NebelPilz")
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	for k in 60:
		var a := rng.randf() * TAU
		var d := rng.randf_range(6.0, EXP_R)
		var m := MeshInstance3D.new()
		m.mesh = pilz
		m.position = EXP_POS + Vector3(cos(a) * d, 0, sin(a) * d)
		m.scale = Vector3.ONE * rng.randf_range(0.7, 2.6)
		m.rotation.y = rng.randf() * TAU
		main.add_child(m)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.2, 0.18, 0.24)
	for k in 28:  # dunkle Riesenstaemme am Rand
		var a := TAU * k / 28.0
		var t := MeshInstance3D.new()
		t.mesh = main._cyl(1.6, 2.4, 40.0, 8)
		t.material_override = tm
		t.position = EXP_POS + Vector3(cos(a), 0, sin(a)) * (EXP_R + rng.randf_range(2, 8)) + Vector3(0, 20, 0)
		main.add_child(t)
	for k in 5:
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 0.7, 1.0)
		l.light_energy = 2.5
		l.omni_range = 40.0
		var a := TAU * k / 5.0
		l.position = EXP_POS + Vector3(cos(a) * 30.0, 6, sin(a) * 30.0)
		main.add_child(l)
	truhe = MeshInstance3D.new()
	truhe.mesh = main.glb_mesh(GLB, "NebelTruhe")
	truhe.position = EXP_POS
	truhe.scale = Vector3.ONE * 1.4
	main.add_child(truhe)
	var heim := MeshInstance3D.new()
	heim.mesh = main.glb_mesh(GLB, "ExpTor")
	heim.position = EXP_POS + Vector3(0, 0, EXP_R - 4.0)
	main.add_child(heim)
	var hn := MeshInstance3D.new()
	hn.mesh = main.glb_mesh(GLB, "ExpNebel")
	hn.position = heim.position
	main.add_child(hn)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	hud.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	hud.add_theme_constant_override("outline_size", 8)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 150
	hud.offset_left = -300
	hud.offset_right = 300
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.visible = false


func _vis() -> void:
	if hud and hud.get_parent() == null and main.ui_root:
		main.ui_root.add_child(hud)
	if tor_nebel:
		tor_nebel.visible = anzahl() >= EXP_NOETIG
		if tor_nebel.visible:
			tor_nebel.scale = Vector3(1.0 + 0.03 * sin(Time.get_ticks_msec() * 0.003), 1, 1)
	var n := mini(anzahl(), 24)
	while steine.size() < n:  # ein Waechter-Stein pro gefallenem Waechter, in Reihen neben dem Tor
		var k := steine.size()
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh(GLB, "WStein")
		m.position = STEIN_POS + Vector3(-(k % 6) * 1.3, 0, (k / 6) * 1.4)
		m.rotation.y = PI
		main.add_child(m)
		steine.append(m)
	if hud:
		var drin: bool = exp_ende > 0.0 and main.local_player != null and main._flat(main.local_player.global_position).distance_to(main._flat(EXP_POS)) < EXP_R + 20.0
		hud.visible = drin
		if drin:
			var rest := maxf(0.0, exp_ende - _now())
			hud.text = "NEBELTAL  %d:%02d   Nebelholz: %d übrig%s" % [int(rest) / 60, int(rest) % 60, _nebel_rest(), "   Truhe offen!" if truhe_auf else ""]
	if truhe:
		truhe.rotation.y = 0.1 * sin(Time.get_ticks_msec() * 0.004) if truhe_auf else 0.0
