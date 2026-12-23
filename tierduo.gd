extends Node
var t: Node
var m: Node
func w(s): await get_tree().create_timer(s).timeout
func sag(x): print("DUO ", x)
func ort(): 
	var r = t.reise("strauss", t.uhr_c())
	return [snappedf(Time.get_unix_time_from_system(), 0.01), snappedf(t.uhr_c() * 720.0, 0.1), r.get("p"), r.get("holz")]
func _ready():
	t = get_parent(); m = t.main
	for i in 600:
		await w(0.2)
		if m.in_game and m.local_player: break
	if "--host" in OS.get_cmdline_user_args(): host()
	else: gast()
func host():
	await w(3)
	m.day_time = 0.4
	var d := {}
	for a in t.FUTTER: d[a] = Time.get_unix_time_from_system() - 9999.0
	m.prog["eier"] = {"da": d}
	if t.fk.tierhof.node == null: t.fk.tierhof.errichten(false)
	m._give(1, "melone", 2)
	sag(["host füttert", t.fuettern(1, "strauss")])
	m.prog.eier["kind"] = [["kueken", "pingu", 1.0]]
	m.wood_store = 0
	m.sync_prog.rpc(m.prog)
	OS.set_environment("XDG_DATA_HOME", OS.get_environment("XDG_DATA_HOME") + "/gast")
	var out := []
	var th := Thread.new()
	th.start(func(): OS.execute(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--tierduo"], out, true))
	for i in 600:
		await w(0.2)
		if m.multiplayer.get_peers().size() > 0 and m._player(m.multiplayer.get_peers()[0]): break
	var c: int = m.multiplayer.get_peers()[0]
	sag(["gast da", c])
	await w(6.0)
	m.inv[c] = {"kokos": 3, "banane": 1}
	m._send_inv(c)
	for i in 58:
		await w(1.0)
		if i % 5 == 0: sag(["host", ort(), "holz im lager", m.wood_store])
	sag(["pingu satt", t.satt("pingu"), "gast hat", m.inv.get(c), "kueken satt", t.satt("kueken")])
	th.wait_to_finish()
	for z in str(out[0]).split("\n"):
		if "DUO" in z or "SCRIPT ERROR" in z or "Tier" in z: print("GAST ", z)
	m.get_tree().quit()
func gast():
	await w(9)
	sag(["gast sieht satt", t.satt("strauss"), t.alle_tiere(), "tierhof", t.fk.tierhof.node != null, "karre", t.node != null])
	t.req_futter.rpc_id(1, "pingu")   # noch viel zu weit weg
	await w(1.5)
	sag(["von weitem gefüttert?", t.satt("pingu")])
	m.local_player.position = Vector3(-62.7, 0.3, 261.5)
	await w(3)
	sag(["vorrat", t.vorrat("pingu"), t.prompt(["napf", "pingu"]), t.prompt(["napf", "kueken"]), t.prompt(["napf", "strauss"])])
	for a in ["kueken", "pingu", "pingu", "quatsch"]: t.req_futter.rpc_id(1, a)
	for i in 30:
		await w(1.0)
		if i % 5 == 0: sag(["gast", ort(), "pingu", t.satt("pingu"), "vorrat", t.vorrat("pingu"), "tut", t.auftrag("pingu")])
	get_tree().quit()
