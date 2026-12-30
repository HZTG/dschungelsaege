extends "res://spaet_ding.gd"
## Der Affe bringt es zurück: ein paar Minuten nach dem Ende von Kapitel 2 (Der Affen-König) läuft jemandem im Wald oder im Camp ein Affe
## hinterher. Er trägt den Stamm, den die Affen ganz am Anfang geklaut haben, mit roter Schleife drum. [E] nimmt ihn an, dann winkt er und geht.
## Der Host sucht den Menschen aus, laufen lässt ihn jeder Rechner selbst. Kommt keiner dazu, versucht er es später wieder.
## Stand: prog.schleife = Name von dem, der ihn bekam

const Figuren := preload("res://figuren.gd")
const NACH := 240.0          # Sekunden nach dem Kapitel
const GEDULD := 150.0
const NAH_ := 2.3
const SAGT := ["U-uh! Warte!", "Der ist für dich!", "Von damals. Mit Schleife!"]
const DANKE := "Nur geliehen! Uh-uh!"

var wartet := 0.0            # Host: läuft hoch, seit alles passt
var gast := 0                # Host: zu wem er läuft
var affe := {}               # {f, zu: Spieler, t, weg: Sekunden seit der Übergabe, wort}
var blase_: Label3D


func reif() -> bool:
	return not main.prog.has("schleife") and int(main.prog.get("kap", {}).get("n", 0)) >= 2


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host(delta)
	if not affe.is_empty():
		_laufen(delta)


func _host(delta: float) -> void:
	if not reif():
		return
	wartet += delta
	if gast != 0:
		if main._player(gast) == null or wartet > NACH + GEDULD:
			gast = 0
			wartet = NACH - 120.0
			fx_.rpc("weg", 0, Vector3.ZERO)
		return
	if wartet < NACH:
		return
	wartet = NACH - 5.0
	for p in main.players_node.get_children():
		var hin := _start(p)
		if hin != Vector3.INF:
			gast = p.peer_id
			wartet = NACH
			fx_.rpc("kommt", gast, hin)
			main._tell(gast, "Da läuft dir ein Affe nach. Er hat etwas für dich!")
			return


## Ein freier Platz hinter ihm, von dem aus der Affe angelaufen kommt. INF = jetzt nicht
func _start(p: Node3D) -> Vector3:
	var pp: Vector3 = p.global_position
	if main.cave_of(pp) >= 0 or p.ride_t >= 0.0 or absf(pp.y - main._ground_y(pp, 0.0)) > 1.5 or p.velocity.length() > 9.0 or main.zone_at(pp) > main.unlocked_zone:
		return Vector3.INF
	for w in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var o: Vector3 = main._flat(pp) + Vector3(sin(p.yaw + w), 0, cos(p.yaw + w)) * 13.0
		if not main._tree_near(o, 0.8) and main.zone_at(o) <= main.unlocked_zone:
			return o
	return Vector3.INF


# ---------------------------------------------------------------- Der Affe

func _kommt(peer: int, von: Vector3) -> void:
	_fort()
	var f: Dictionary = Figuren.bauen(main, main, "affe", von)
	var last := Node3D.new()  # der Stamm liegt quer auf beiden Armen
	last.position = Vector3(0, 0.8, -0.52)
	(f.k as Node3D).add_child(last)
	sp.nest._teil(last, "winter", "Sitzstamm", Vector3(0, -0.2, 0), Vector3.ZERO, 0.52)
	for t in [["Schleife", Vector3(0, 0.2, 0), 1.5]]:
		var s: MeshInstance3D = sp.nest._teil(last, "einfall168", t[0], t[1], Vector3.ZERO, t[2])
		s.material_override = _rot()
	var b := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.235
	bm.bottom_radius = 0.235
	bm.height = 0.1
	bm.radial_segments = 10
	b.mesh = bm
	b.rotation.z = PI / 2.0
	b.material_override = _rot()
	last.add_child(b)
	f.arm_l.rotation.x = 1.35
	f.arm_r.rotation.x = 1.35
	main.laufregel.dazu(f.n, 1.3)
	affe = {"f": f, "last": last, "zu": peer, "t": 0.0, "weg": -1.0, "wort": -1}
	blase_ = main.funktionen.blase(f.n, 2.1)
	ton("kicher", von, 0.0, 1.2)


func _rot() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.13, 0.15)
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _fort() -> void:
	if not affe.is_empty() and is_instance_valid(affe.f.n):
		affe.f.n.queue_free()
	affe = {}


func _laufen(delta: float) -> void:
	var n: Node3D = affe.f.n
	var p: Node3D = main._player(affe.zu)
	affe.t += delta
	if affe.weg >= 0.0:
		affe.weg += delta
	if affe.weg > 6.0 or p == null and affe.weg < 0.0:
		main.chips(n.global_position + Vector3(0, 0.6, 0), Color(0.4, 0.75, 0.3), 14)
		_fort()
		return
	var zu: Vector3 = main._flat(p.global_position - n.global_position) if p else Vector3.BACK
	var geht := false
	if affe.weg > 2.2:
		zu = -zu
		geht = true
	elif affe.weg < 0.0:
		geht = zu.length() > NAH_
	if geht:
		var schritt: float = minf(8.5 if zu.length() > 7.0 else 5.0, zu.length() * 4.0) * delta
		var hier: Vector3 = main._flat(n.global_position)
		n.global_position = main.lplan.geh(affe, hier, hier + zu.normalized() * 8.0 if affe.weg > 2.2 else hier + zu, schritt, delta, true)
		n.global_position.y = main._ground_y(n.global_position, 0.0)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 9.0))
	(affe.f.k as Node3D).position.y = absf(sin(affe.t * 9.0)) * (0.16 if geht else 0.03)
	affe.f.bein_l.rotation.x = sin(affe.t * 13.0) * 0.8 if geht else 0.0
	affe.f.bein_r.rotation.x = -affe.f.bein_l.rotation.x
	if affe.weg >= 0.0:
		affe.f.arm_r.rotation.x = 2.6
		affe.f.arm_r.rotation.z = 0.5 * sin(affe.t * 11.0)
		return
	var w := int(affe.t / 3.5)
	if w != affe.wort:
		affe.wort = w
		blase_.text = SAGT[mini(w, 2) if w < 3 else w % 3]


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if affe.is_empty() or affe.weg >= 0.0 or not schaut(affe.f.n.global_position + Vector3(0, 0.9, 0), 3.6, 0.7):
		return []
	return ["stamm"]


func prompt(_t: Array) -> String:
	return "[E] Den Stamm mit Schleife annehmen"


func use(_t: Array) -> void:
	nimm.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func nimm() -> void:
	if not multiplayer.is_server() or gast == 0 or not reif():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(gast)
	if p == null or not bei(s, p.global_position, 7.0):
		return
	main.prog["schleife"] = main._pname(s)
	gast = 0
	var g: float = 25.0 * main.zone_value(main.unlocked_zone) * main.lohn_mult()
	main.money += g
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Ein Affe hat %s euren allerersten geklauten Stamm zurückgebracht. Mit Schleife und Zinsen! +%s Geld" % [main._pname(s), main.fmt(g)])
	fx_.rpc("danke", s, Vector3.ZERO)


@rpc("authority", "call_local", "reliable")
func fx_(was: String, peer: int, von: Vector3) -> void:
	if headless:
		return
	match was:
		"kommt":
			_kommt(peer, von)
		"weg":
			_fort()
		"danke":
			if affe.is_empty():
				return
			affe.weg = 0.0
			affe.last.visible = false
			blase_.text = DANKE
			ton("kicher", affe.f.n.global_position, 0.0, 1.35)
			main.confetti_at(affe.f.n.global_position + Vector3(0, 1.4, 0))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var alt := [lp.global_position, main.money, main.prog.get("kap"), main.prog.get("schleife"), lp.velocity]
	main.prog.erase("schleife")
	main.prog["kap"] = {"n": 1}
	lp.global_position = main._flat(main.CENTER) + Vector3(0, 0.2, 30.0)
	lp.velocity = Vector3.ZERO
	wartet = 0.0
	_host(NACH + 1.0)
	if gast != 0 or wartet > 0.0:
		f.append("schleife zu früh")
	main.prog["kap"] = {"n": 2}
	for i in 60:  # der freie Platz kann ein paar Anläufe brauchen
		if gast == 0:
			wartet = NACH
			lp.yaw = i * 0.7
			_host(0.1)
	if gast == 0:
		f.append("schleife kommt nicht")
	var g: float = main.money
	nimm()
	if str(main.prog.get("schleife", "")) != main._pname(1) or main.money <= g:
		f.append("schleife nicht angenommen")
	g = main.money
	gast = 1
	nimm()
	_host(NACH + 1.0)
	if main.money != g or reif():
		f.append("schleife zweimal")
	gast = 0
	wartet = 0.0
	lp.global_position = alt[0]
	lp.velocity = alt[4]
	main.money = alt[1]
	for k in [["kap", alt[2]], ["schleife", alt[3]]]:
		if k[1] == null:
			main.prog.erase(k[0])
		else:
			main.prog[k[0]] = k[1]
	return f


## Kontrollbild (--nestbild)
func posen() -> void:
	main.shot_posen.append(["nest_schleife", func():
		var a: Vector3 = main.zonen._weg_punkt(2, (main.ZR[8] + main.ZR[9]) * 0.5)
		main.unlocked_zone = 25
		main._pose(a, main.zonen._weg_punkt(2, (main.ZR[8] + main.ZR[9]) * 0.5 + 10.0), -0.12)
		main.zonen.sofort(a)
		var lp = main.local_player
		_kommt(lp.peer_id, a + Vector3(-sin(lp.yaw), 0, -cos(lp.yaw)) * 6.0)
		await get_tree().create_timer(4.5).timeout])
