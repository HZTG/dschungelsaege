extends Node
# nur Test, wird nicht eingecheckt
var main: Node
var rolle := "wirt"
func p(t) -> void: print("ZWEI %s: %s" % [rolle, t])
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	rolle = "gast" if "--gast" in a else "spaet" if "--spaet" in a else "wirt"
	lauf()
func kind(r: String) -> void:
	OS.set_environment("XDG_DATA_HOME", "/tmp/daten_" + r)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--join=127.0.0.1", "--port=7000", "--zweitest", "--" + r])
func lauf() -> void:
	while not main.in_game or main.local_player == null or main.haus == null or main.haus.grund.is_empty():
		await w(0.5)
	var h: Node = main.haus
	var e: Node = main.funktionen.einrichten
	var b: Node = main.funktionen.hausbesuch
	var ich: String = main.local_player.player_name
	p("da als %s" % ich)
	if rolle == "wirt":
		await w(10)
		kind("gast")
		while main.players_node.get_child_count() < 2: await w(0.5)
		await w(8)
		var gast: String = main._pname(main.players_node.get_child(1).peer_id)
		var d: Dictionary = e.probe()
		main.prog["haus"] = {ich: d, gast: {"st": 2, "holz": 50.0, "m": {"bett": 1, "tisch": 1}}}
		main.sync_prog.rpc(main.prog)
		p("Gast heißt %s, Plätze %s" % [gast, h.namen()])
		await w(16)
		p("Haus vom Gast %s" % [h.daten(gast)])
		p("sitzt %s, geklingelt %s, Gast steht %.2f m vom Sofa" % [b.sitzt, b.ab, main.players_node.get_child(1).global_position.distance_to(b.sitz_ort([0, "sofa", 0]).origin)])
		kind("spaet")
		await w(50)
		p("fertig, sitzt %s" % [b.sitzt])
		get_tree().quit()
	elif rolle == "gast":
		while h.daten(ich).get("st", 0) != 2: await w(0.3)
		await w(2)
		main.local_player.global_position = h._welt(1, h.HAUS_POS + Vector3(0, 0.3, 0))
		await w(1.5)
		h.req_bauen.rpc_id(1, "stuhl")
		await w(1)
		p("Stuhl gebaut %s" % [h.daten(ich)])
		e.req_stellen.rpc_id(1, "stuhl", [0.8, 0.2, 1])
		e.req_stellen.rpc_id(1, "tisch", [0.8, 0.2, 1])
		e.req_stellen.rpc_id(1, "sofa", [0.0, 0.0, 0])
		await w(1)
		p("Stuhl steht %s" % [e.ort(h.daten(ich), "stuhl", 2)])
		main.local_player.global_position = h._welt(0, h.HAUS_POS + Vector3(0, 0.3, -3.4))
		await w(1)
		b.req_klingel.rpc_id(1, 0)
		await w(1)
		main.local_player.global_position = h._welt(0, h.HAUS_POS + Vector3(0, 0.3, 0))
		b.use(["setzen", 0, "sofa"])
		await w(3)
		p("sitze %s, Tür %s, Sofa %.2f" % [b.mein, b.ab, main.local_player.global_position.distance_to(b.sitz_ort([0, "sofa", 0]).origin)])
		b.use(["sitzt"])
		await w(60)
	else:
		await w(8)
		p("sieht sitzen %s, Haus %s, namen %s" % [b.sitzt, h.daten(h.namen()[1]).get("p"), h.namen()])
		await w(60)
