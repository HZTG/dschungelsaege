extends Node
## NUR ZUM PRÜFEN, kommt nicht ins Spiel
var main: Node
var gast := false
var g: Node

func _ready() -> void:
	lauf()

func w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func sag(t: String) -> void:
	print("ZWEI ", "GAST " if gast else "HOST ", t)

func bild() -> String:
	return "s=%d p=%d art=%s d=%s tiere=%s traegt=%s special=%s node=%s gebaut=%s won=%s" % [g.s(), g.ph(), g.art(), g.mf().get("d"), g.tier_st, g.traegt.keys(), main.specials.has(0), g.node != null, g.gebaut, main.won]

var halt_ := Vector3.INF

func stell(p: Vector3) -> void:
	halt_ = p

func _physics_process(_d: float) -> void:
	if halt_ != Vector3.INF:  # ohne Bild gibt es keine Böden
		main.local_player.velocity = Vector3.ZERO
		main.local_player.global_position = g.welt(halt_)

func lauf() -> void:
	while not main.in_game or main.local_player == null or main.draussen == null or main.prog.is_empty():
		await w(0.5)
	g = main.draussen.spaet.dinge[25]
	if gast:
		await als_gast()
	else:
		await als_host()

func als_host() -> void:
	main.unlocked_zone = 25
	main.cfg.tut = 99
	g.setze_er(3, 0)
	g.stufe_setzen(3)
	g.aufgabe_setzen(1)
	g.tier_st[0] = -1
	g.plus(0, 1.0)
	stell(g.P(0, 6, 53))
	sag("vor dem Gast " + bild())
	OS.set_environment("XDG_DATA_HOME", "/tmp/gastordner")
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--megagast"])
	sag("Gast gestartet %d" % pid)
	for n in 200:
		await w(1.0)
		if main.players_node.get_child_count() >= 2:
			break
	sag("Spieler %d" % main.players_node.get_child_count())
	await w(40.0)
	sag("nach den Tieren " + bild())
	g.stufe_setzen(1)
	await w(25.0)
	sag("nach dem Tor " + bild())
	main.prog.mf["e"] = "faellen"
	g.stufe_setzen(7)
	g.aufgabe_setzen(2)
	stell(g.P(200, 40, 1))
	await w(75.0)
	sag("am Ende " + bild())
	await w(20.0)
	sag("fertig")
	OS.kill(pid)
	get_tree().quit()

func bis(f: Callable, sek: float) -> bool:
	for n in int(sek * 4):
		if f.call():
			return true
		await w(0.25)
	return false

func als_gast() -> void:
	await w(6.0)
	sag("angekommen " + bild())
	stell(g.tier_ort(1) + Vector3(0, 0.5, 0))
	await w(1.5)
	main.draussen.spaet.req.rpc_id(1, 25, "nehmen", 1)
	await w(1.5)
	sag("nimmt ein Tier " + bild())
	stell(g.teil_ort("tier", 1) + Vector3(0, 0.5, 0))
	await w(1.5)
	main.draussen.spaet.req.rpc_id(1, 25, "nest", 1)
	await w(1.5)
	sag("Tier zu Hause " + bild())
	sag("tor da: %s" % await bis(func(): return g.s() == 1, 90.0))
	stell(g.teil_ort("tor", 2) * 1.15 + Vector3(0, 0.5, 0))
	await w(1.5)
	for n in 14:
		main.req_chop_special.rpc_id(1, 0, false)
		await w(1.0)
	sag("Tor gehackt " + bild())
	sag("spalt da: %s" % await bis(func(): return g.art() == "spalt", 90.0))
	for i in 3:
		stell(g.teil_ort("spalt", i) * 1.2 + Vector3(0, 0.5, 0))
		await w(1.0)
		for n in 200:
			if g.s() == 8 or g.anteil(i) >= 1.0:
				break
			main.req_chop_special.rpc_id(1, 0, false)
			await w(0.12)
	sag("gefällt " + bild())
	await w(20.0)
	sag("danach %s fall.t=%.1f Streifen frei=%s" % [bild(), g.fall.t, Array(g.fall._streifen()).all(func(i): return main.t_state[i] == 2)])
