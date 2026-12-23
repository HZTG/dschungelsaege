extends Node
var m
func w(t): await get_tree().create_timer(t).timeout
func sag(x): print("ZWEI %s: %s" % ["host" if multiplayer.is_server() else "gast", x])
func lage_(): return [m.funktionen.kasduell.phase, m.funktionen.kasduell.art, snappedf(m.funktionen.kasduell.zeit, 0.1), m.funktionen.kasduell.punkte, m.prog.get("kasi", {}), "tafel", m.funktionen.kasduell.node != null]
func hin(p): m.local_player.global_position = p + Vector3(0 if multiplayer.is_server() else -2.0, 0.3, 0); m.local_player.velocity = Vector3.ZERO
func bis(f: Callable, s: float) -> bool:
	var t := 0.0
	while t < s:
		if f.call(): return true
		await w(0.25); t += 0.25
	return false
func _ready(): go()
func go():
	m = get_parent()
	while not (m.in_game and m.local_player): await w(0.2)
	var k = m.funktionen.kasduell
	var host: bool = multiplayer.is_server()
	if host:
		await w(4)
		m.prog["rival"] = {"s": 6, "n": 0}
		m.prog["spass169"] = {"da": ["bowling", "kuerbisball"], "t": 0.0}
		m.unlocked_zone = 10
		m.prog["kasi"] = {"w": 4, "l": 1, "hut": "kasi", "tag": 0, "zul": [], "st": {"axt": 0.95}}
		m.sync_prog.rpc(m.prog)
		await w(3)
		k._stand("da", "axt")
		await w(2)
		OS.set_environment("XDG_DATA_HOME", OS.get_environment("XDG_DATA_HOME") + "2")
		sag("starte gast %d" % OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--zweitest"]))
		sag(await bis(func(): return m.players_node.get_child_count() > 1, 200))
	await w(6)
	sag(lage_())
	var b = m.funktionen.bowling
	var f = m.funktionen.kuerbisball
	hin(k.VOR)
	await w(2)
	if not host: k.req_antwort.rpc_id(1, true)
	await w(3)
	sag(lage_())
	if not host: m.feste.req_wurf.rpc_id(1, 50)
	await w(2)
	sag(lage_())
	if host: m.feste.req_wurf(100)
	await w(3)
	sag(lage_()); sag("huhn %s" % k.wir_tragen())
	await bis(func(): return k.phase == "", 90)
	await w(1)
	sag(["nach dem Heimweg", lage_()])
	for a in ["bowling", "duell"]:
		await w(3)
		if host: k._stand("da", a)
		await w(2)
		hin(k.VOR)
		await w(2)
		if host:
			sag(["vor antwort", m._sender(), m.local_player.global_position, m._player(1).global_position, k.da(1, 12.0), k.phase])
			k.req_antwort.rpc_id(1, true)
		await w(2)
		var o = b if a == "bowling" else m.funktionen.duell
		hin(o.node.global_transform * (Vector3(-2.2, 0, -7) if a == "bowling" else Vector3(1.0, 0, -3)))
		await w(2)
		if a == "bowling": b.req_dazu.rpc_id(1)
		elif host: o.req_start.rpc_id(1, "saegen", 0)
		await w(3)
		sag([a, o.phase, o.leute if a == "bowling" else o.namen])
		var fertig := [false]
		var t := 0.0
		while t < 260 and k.phase == "lauf":
			if a == "bowling" and b.mein_zug(): b.druck(true)
			await w(0.4); t += 0.4
			if a == "duell" and host and o.phase == "": o.req_start.rpc_id(1, "saegen", 0)
			if int(t * 10) % 200 < 4: sag([k.punkte, o.phase])
		sag([a, "fertig nach %.0f" % t, o.leute if a == "bowling" else o.fort, lage_()])
		await bis(func(): return k.phase == "", 100)
	sag("ende")
	await w(2 if not host else 5)
	get_tree().quit()
