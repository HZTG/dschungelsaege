extends "res://tier216.gd"
## Update 216 Das Kapi kann mehr: es schwimmt und trägt dich dabei (im Meer vor den Inseln und in jedem Teich taucht es bis zum Bauch ein),
## es zieht einen Karren mit Platz für Holz, und abends sitzt es bei der Band im Publikum.
## player.gd fragt tief(p) (so weit sinken Kapi und Reiter ein) und schwimm(p) (oben bleiben im Meer), main.bag_cap fragt platz(peer).
## Daten: prog.kapimehr {bau: 1, an: [Namen, deren Kapi gerade den Karren zieht]}

const PLATZ := AABB(Vector3(-0.9, 0, -1.9), Vector3(1.8, 1.6, 3.8))
const RINGE := [16.0]
const HOLZ := 40                   # so viel kostet der Karren einmal, aus dem Holzlager
const PLATZ_MEHR := 5              # so viele Stämme trägt er
const HOEHE_MEER := -1.0           # so tief hängt das Kapi im Meer, der Rücken bleibt trocken
const TAUCH := 0.5
const SITZ := Vector3(-3.0, 0, 5.2)   # im Publikum, von der Trommel aus (z = zum Feuer)
const TIERFIGUR := preload("res://tierfigur.gd")

var karre: Node3D                  # der Karren an seinem Platz
var schild_: Label3D
var wagen := {}                    # Nummer -> {n, raeder, holz}
var tiefe := {}                    # Nummer -> gerade so tief im Wasser
var becken: Array = []             # [Node3D, Mitte im Ort, halbe Breite x, z]
var suche_t := 0.0
var spritz_t := {}
var fan: Node3D                    # das Kapi vor der Bühne
var fan_n: Node3D
var stimme := 0.0


func _init() -> void:
	_init_216("kapimehr")
	titel = "Kapi-Karren"


func bauen() -> void:
	node = Node3D.new()
	node.name = "KapiKarren"
	main.add_child(node)
	fk.verstecken(self)
	karre = _karren(node)
	karre.position = Vector3(0, 0, 0.9)
	fk.rolle(node, 0.05, 1.3, Vector3(-0.75, 0.65, -1.75), Color(0.36, 0.2, 0.11), 7)
	fk.kiste(node, Vector3(0.9, 0.5, 0.06), Vector3(-0.4, 1.2, -1.75), Color(0.5, 0.32, 0.17))
	schild_ = fk.schild(node, "", Vector3(-0.4, 1.2, -1.785), 24, Color(1, 0.9, 0.6))
	fk.kollision(node, [[Vector3(1.2, 0.9, 1.6), Vector3(0, 0.45, 0.9)]])


func _karren(eltern: Node3D) -> Node3D:
	var n := Node3D.new()
	eltern.add_child(n)
	neu("KapiKarren", Vector3.ZERO, n)
	for s in [-1.0, 1.0]:
		neu("KapiRad", Vector3(s * 0.68, 0.4, 0.1), n)
	return n


func daten() -> Dictionary:
	return main.prog.get("kapimehr", {})


func zieht(nm: String) -> bool:
	return nm in daten().get("an", [])


## Für main.bag_cap: mehr Platz, solange der Karren am Kapi hängt
func platz(peer: int) -> int:
	return PLATZ_MEHR if daten().has("an") and main.kapi_lvl() > 0 and zieht(main._pname(peer)) else 0


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_karren() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 6.0):
		return
	if main.kapi_lvl() < 1:
		main._tell(s, "Der Karren braucht ein Kapi. Das gibt es nebenan im Kapi-Stall.")
		return
	var d: Dictionary = main.prog.get_or_add("kapimehr", {})
	if not d.has("bau"):
		if main.wood_store < HOLZ:
			main._tell(s, "Für den Karren braucht ihr %d Holz im Holzlager. Da sind %d." % [HOLZ, main.wood_store])
			return
		main.wood_store -= HOLZ
		main._fill_racks()
		d["bau"] = 1
		main._send_team(0, "%s hat den Kapi-Karren gebaut! Jeder kann ihn an sein Kapi hängen." % main._pname(s))
	var l: Array = d.get_or_add("an", [])
	var nm: String = main._pname(s)
	if nm in l:
		l.erase(nm)
		main._tell(s, "Der Karren steht wieder am Kapi-Stall.")
	else:
		l.append(nm)
		main._tell(s, "Dein Kapi zieht jetzt den Karren: Platz für %d Stämme mehr. Steig auf und los!" % PLATZ_MEHR if not main.mobile else "Dein Kapi zieht jetzt den Karren: Platz für %d Stämme mehr." % PLATZ_MEHR)
	main.sync_prog.rpc(main.prog)
	hak_fx.rpc()


@rpc("authority", "call_local", "reliable")
func hak_fx() -> void:
	ton("klack", node.global_position + Vector3(0, 0.6, 0), 0.0, 0.8)
	if hier(20.0):
		main.chips(node.global_position + Vector3(0, 0.6, 0), Color(0.7, 0.5, 0.3), 10)


# ---------------------------------------------------------------- Schwimmen

func im_meer(p: Node3D) -> bool:
	return p.reittier != "strauss" and p.global_position.z < -330.0 and p.global_position.y < -0.35 and main.ride_kind == "" and not main.draussen.insel.eigenes_wasser(p.global_position)


## Nur der eigene Spieler, kurz vor move_and_slide: das Kapi treibt oben. An Steg und Strand hüpft es von allein hinaus
func schwimm(p: Node3D, delta: float) -> void:
	var y: float = p.global_position.y
	if p.velocity.y > 1.0 and y > HOEHE_MEER + 0.2:
		return
	p.velocity.y = clampf((HOEHE_MEER + sin(Time.get_ticks_msec() * 0.002) * 0.06 - y) * 5.0, -3.0, 4.0)
	p.velocity.x *= 0.75
	p.velocity.z *= 0.75
	if p.is_on_wall() and Vector2(p.lauf).length() > 1.0 or Input.is_action_just_pressed("jump") and p._playing():
		p.velocity.y = 8.5
		ton("platsch", p.global_position, -4.0)
	if absf(p.global_position.x) > 170.0:  # weit draußen dreht es um
		p.velocity.x = -signf(p.global_position.x) * 3.0


## So tief sinken Kapi und Reiter in einen Teich ein (player.ritt_y)
func tief(p: Node3D) -> float:
	return tiefe.get(p.peer_id, 0.0)


func _becken_suchen() -> void:
	becken.clear()
	var b: Node = fk.biber
	if b.node and b.wasser and b.wasser.visible:
		becken.append([b.node, b.SEE, b.RX * b.gr, b.RZ * b.gr])
	if fk.spiegelteich.node and fk.spiegelteich.node.visible:
		becken.append([fk.spiegelteich.node, Vector3.ZERO, 2.4, 2.4])
	if fk.otterbach.node and fk.otterbach.node.visible:
		becken.append([fk.otterbach.node, fk.otterbach.TEICH, 2.9, 3.2])


func _im_becken(o: Vector3) -> bool:
	for b in becken:
		if is_instance_valid(b[0]) and b[0].global_position.distance_squared_to(o) < 400.0:
			var l: Vector3 = b[0].global_transform.affine_inverse() * o - b[1]
			if Vector2(l.x / maxf(0.1, b[2]), l.z / maxf(0.1, b[3])).length() < 0.95:
				return true
	return false


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if not ort_da():
		return
	if headless:
		return
	suche_t -= delta
	if suche_t <= 0.0:
		suche_t = 2.0
		_becken_suchen()
		_schild_text()
	for p in main.players_node.get_children():
		var id: int = p.peer_id
		var meer: bool = p.riding and p.global_position.z < -330.0 and p.global_position.y < -0.5
		var nass: bool = p.riding and (meer or p.global_position.y < 0.6 and _im_becken(p.global_position))
		tiefe[id] = move_toward(float(tiefe.get(id, 0.0)), TAUCH if nass and not meer else 0.0, delta * 1.6)
		if nass:
			_spritzen(p, delta)
		_wagen(p, delta)
	for id in wagen.keys():
		if main._player(id) == null:
			wagen[id].n.queue_free()
			wagen.erase(id)
	_publikum(delta)


func _spritzen(p: Node3D, delta: float) -> void:
	var id: int = p.peer_id
	var alt: Vector3 = p.get_meta("kapi_ort", p.global_position)
	p.set_meta("kapi_ort", p.global_position)
	var tempo: float = main._flat(p.global_position - alt).length() / maxf(delta, 0.001)
	spritz_t[id] = float(spritz_t.get(id, 0.0)) - delta * clampf(tempo, 0.4, 6.0)
	if float(spritz_t[id]) <= 0.0 and main.local_player.global_position.distance_squared_to(p.global_position) < 900.0:
		spritz_t[id] = 2.2
		main.chips(p.global_position + Vector3(0, 0.95 if p.global_position.y < -0.5 else 0.15, 0) - Vector3(sin(p.yaw), 0, cos(p.yaw)) * 0.9, Color(0.75, 0.92, 1.0), 7)
		ton("plumps" if randf() < 0.3 else "spritz", p.global_position, -14.0, randf_range(0.9, 1.3))


## Der Karren hängt hinten am Kapi: die Stangen links und rechts am Bauch entlang
func _wagen(p: Node3D, delta: float) -> void:
	var id: int = p.peer_id
	var soll: bool = p.riding and p.reittier == "kapi" and zieht(str(p.player_name)) and tiefe.get(id, 0.0) < 0.1 and p.global_position.y > -0.5
	if soll and not wagen.has(id):
		var n := _karren(p)
		var holz := []
		for i in 6:
			var h := neu("WackelStamm%d" % (i % 4), Vector3(-0.32 + (i % 3) * 0.32, 0.73 + (i / 3) * 0.27, 0), n, PI / 2, 0.92)
			holz.append(h)
		wagen[id] = {"n": n, "holz": holz, "ry": p.yaw, "alt": p.global_position}
	elif not soll and wagen.has(id):
		wagen[id].n.queue_free()
		wagen.erase(id)
	if not soll:
		return
	var w: Dictionary = wagen[id]
	w.ry = lerp_angle(float(w.ry), p.yaw, minf(1.0, delta * 9.0))
	w.n.rotation.y = w.ry
	w.n.position = Basis(Vector3.UP, w.ry) * Vector3(0, 0, 2.05)
	var weg_: float = main._flat(p.global_position - w.alt).length()
	w.alt = p.global_position
	for i in [1, 2]:
		w.n.get_child(i).rotation.x -= weg_ / 0.4
	w.n.position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * 0.03 if weg_ > 0.01 else 0.0
	var k := int(main.carry.get(id, 0))
	for i in w.holz.size():
		w.holz[i].visible = k > i * 3


func _schild_text() -> void:
	schild_.text = tr("KAPI-KARREN") if daten().has("bau") else tr("KAPI-KARREN") + "\n" + tr("%d Holz") % HOLZ
	karre.visible = not zieht(ich_name())


func ich_name() -> String:
	return main._pname(ich_id())


## Abends sitzt ein Kapi vor der Band und wippt mit. Im Stall fehlt es so lange
func _publikum(delta: float) -> void:
	var soll: bool = fk.abend() and main.kapi_lvl() > 0 and main.local_player != null and main._dist_c(main.local_player.global_position) < 60.0
	if soll and fan == null:
		fan_n = Node3D.new()
		main.add_child(fan_n)
		var zu: Vector3 = main._flat(main.FIRE_POS - main.drum_p).normalized()
		fan_n.global_position = main._flat(main.drum_p) + zu * SITZ.z + zu.cross(Vector3.UP) * SITZ.x
		var blick_: Vector3 = main.drum_p - fan_n.global_position
		fan_n.rotation.y = atan2(-blick_.x, -blick_.z)
		fan = TIERFIGUR.neu(main, "kapi", fan_n)
		fan.scale = Vector3.ONE * 0.8
	elif not soll and fan != null:
		fan_n.queue_free()
		fan = null
	var im_stall: Array = fk.kapistall.kapis
	if not im_stall.is_empty() and main.kapi_lvl() > 0:
		im_stall[0].n.visible = fan == null
	if fan == null:
		return
	stimme -= delta
	var t := Time.get_ticks_msec() * 0.001
	fan.bewegen(delta, 0.0, "")
	fan.koerper.rotation.x = 0.28  # sitzt auf dem Hintern
	fan.koerper.rotation.z = sin(t * 3.6) * 0.07
	fan.koerper.position.y = -0.1 + absf(sin(t * 3.6)) * 0.05
	for b in 2:
		fan.beine[b].rotation.x = -0.25 + sin(t * 7.2 + b * PI) * 0.2
	for b in [2, 3]:
		fan.beine[b].rotation.x = 1.1
	fan.kopf.rotation.z = sin(t * 1.8) * 0.16


func target(_p: Vector3) -> Array:
	if headless or node == null:
		return []
	if fan and fk.schaut(fan_n.global_position + Vector3(0, 0.8, 0), 3.2, 0.85):
		return ["fan"]
	return ["karren"] if node.visible and fk.schaut(wo(Vector3(0, 0.6, 0)), 4.2, 0.75) else []


func prompt(t: Array) -> String:
	if t[0] == "fan":
		return "[E] Kapi im Publikum kraulen"
	if not daten().has("bau"):
		return "[E] Kapi-Karren bauen (%d Holz)" % HOLZ
	return "[E] Karren wieder abstellen" if zieht(ich_name()) else "[E] Karren ans Kapi hängen"


func use(t: Array) -> void:
	if t[0] == "fan":
		ton("kapi" if stimme <= 0.0 else "schnurr", fan_n.global_position, -2.0)
		stimme = 3.0
		main.float_text(fan_n.global_position + Vector3(0, 1.7, 0), ["Fiep! Lauter!", "Fiep fiep!", "Zugabe!"].pick_random(), Color(1, 0.85, 0.5), 60)
		return
	req_karren.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	probe = true
	var alt = main.prog.get("kapimehr")
	var kapi_alt = main.prog.get("kapi")
	var merk := [node.visible, main.local_player.global_position, main.wood_store]
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0.2, -2.0)
	main.prog.erase("kapimehr")
	main.prog["kapi"] = 1
	main.wood_store = HOLZ - 1
	req_karren()
	if daten().has("bau"):
		f.append("kapimehr: Karren ohne genug Holz gebaut")
	main.wood_store = HOLZ
	var vorher: int = main.bag_cap(ich_id())
	req_karren()
	if main.wood_store != 0 or main.bag_cap(ich_id()) != vorher + PLATZ_MEHR:
		f.append("kapimehr: Karren zählt nicht (%d, %d)" % [main.wood_store, main.bag_cap(ich_id()) - vorher])
	req_karren()
	if main.bag_cap(ich_id()) != vorher:
		f.append("kapimehr: Karren geht nicht ab")
	main.wood_store = merk[2]
	node.visible = merk[0]
	main.local_player.global_position = merk[1]
	main.prog.erase("kapimehr")
	if alt != null:
		main.prog["kapimehr"] = alt
	if kapi_alt == null:
		main.prog.erase("kapi")
	else:
		main.prog["kapi"] = kapi_alt
	probe = false
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["kapi_karren_platz", func():
		main.day_time = 0.45
		main.prog["kapi"] = 2
		main._pose(wo(Vector3(-1.6, 0.3, -4.6)), wo(Vector3(0, 0.3, 0)), 0.0)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["kapi_karren", func():
		main.prog["kapimehr"] = {"bau": 1, "an": [ich_name()]}
		main._pose(Vector3(0, 0.3, 300), Vector3(1.2, 0.3, 298), 0.0)
		main.carry[ich_id()] = 14
		main.local_player.aufsitzen("kapi")
		bildkamera(Vector3(-4.2, 2.4, 299.0), Vector3(-0.3, 0.8, 300.6))
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["kapi_schwimmt", func():
		main.carry[ich_id()] = 0
		main._pose(Vector3(4, -0.9, -1262), Vector3(8, -0.9, -1280), 0.0)
		await get_tree().create_timer(1.2).timeout
		var p: Vector3 = main.local_player.global_position
		bildkamera(p + Vector3(-3.6, 2.4, -3.2), p + Vector3(0, 0.6, 0))
		await get_tree().create_timer(0.6).timeout
		print("KAPI schwimmt ", p, " Bild ", main.local_player.global_position)])
	main.shot_posen.append(["kapi_band", func():
		bildkamera(Vector3.ZERO, Vector3.ZERO, true)
		main.local_player.riding = false
		main.day_time = 0.75
		main._pose(main.FIRE_POS + Vector3(-3.5, 0.3, 4.0), main._flat(main.drum_p), 0.0)
		await get_tree().create_timer(2.0).timeout
		main.local_player.riding = false])
