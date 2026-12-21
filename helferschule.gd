extends Node
## Update 97 "Helfer-Schule" (Adrian 18:14: "die helfer noch ausbauen gefällt mir noch nicht so").
## Neben dem Helfer-Markt steht ein Übungsplatz: Seilring, Übungsklotz, Rang-Tafel.
## Helfer auf die Schulter nehmen (Update 96), hertragen, im Ring absetzen: er trainiert am Klotz bis zum nächsten Rang.
## Dafür braucht er Erfahrung (Level aus der Arbeit), Geld, und der Helfer-Markt muss hoch genug ausgebaut sein.
## Jeder Rang macht ihn schneller (kein extra Geld: Helfer bleiben Nebensache), er wird langsamer müde und trägt sichtbar neue Ausrüstung.
## Daten in prog.hw[i]: rang (0..5), tr_end (Unix-Zeit, solange er trainiert), tr_slot. Modelle: art/helferschule.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/helferschule.glb"
const MAX_RANG := 5
const RANG_NAME := ["Neuling", "Geselle", "Vorarbeiter", "Profi", "Holz-Ass", "Meister"]
const RANG_LVL := [0, 2, 5, 8, 12, 16]           # nötiges Helfer-Level (Erfahrung aus der Arbeit)
const RANG_ZEIT := [0, 40, 70, 110, 160, 220]    # Sekunden Training
const RANG_ZONE := [1, 1, 2, 5, 9, 14]           # Preis wie eine Station dieser Zone
const TUCH := [Color.WHITE, Color(0.35, 0.7, 0.3), Color(0.25, 0.5, 0.9), Color(0.85, 0.2, 0.15), Color(0.6, 0.3, 0.8), Color(1.0, 0.8, 0.25)]
const RING_R := 2.8
const PLATZ := AABB(Vector3(-3.3, 0.1, -3.3), Vector3(6.6, 2.5, 7.0))  # Ring + Tafel dahinter

var node: Node3D
var tafel: Label3D
var platz_t := 0.0
var platziert := 0
var acc := 0.0


# ================================================================ Regeln

func rang(hw: Dictionary) -> int:
	return clampi(int(hw.get("rang", 0)), 0, MAX_RANG)


func trainiert(hw: Dictionary) -> bool:
	return hw.has("tr_end")


func max_rang() -> int:
	return main.stationen.stufe("huette") if main.stationen else 1


func preis(hw: Dictionary) -> float:
	var n := rang(hw) + 1
	return main.zone_price(RANG_ZONE[n]) * 0.25 if n <= MAX_RANG else 0.0


## "" = darf trainieren, sonst der Grund
func lock(hw: Dictionary) -> String:
	var n := rang(hw) + 1
	if n > MAX_RANG:
		return "%s ist schon Meister" % hw.n
	if main.hw_lvl(hw) < RANG_LVL[n]:  # Update 106: nur noch das Level zählt (kein extra Markt-Stern)
		return "%s braucht Level %d für die Prüfung zum %s (hat %d): erst noch arbeiten" % [hw.n, RANG_LVL[n], RANG_NAME[n], main.hw_lvl(hw)]
	return ""


## Wirkung, von main.gd benutzt
func tempo(hw: Dictionary) -> float:
	return 1.0 + 0.12 * rang(hw)


func muede(hw: Dictionary) -> float:
	return 1.0 - 0.1 * rang(hw)


# ================================================================ Welt

func bauen() -> void:
	if node:
		node.queue_free()
	node = null
	var st: Node3D = main.station_nodes.get("huette")
	if st == null:
		return
	node = Node3D.new()
	node.name = "Uebungsplatz"
	main.add_child(node)
	for p in [["Uebungsring", Vector3.ZERO], ["Uebungsklotz", Vector3.ZERO], ["Rangtafel", Vector3(0, 0, 3.3)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, p[0])
		mi.position = p[1]
		node.add_child(mi)
	_kiste(Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.3))       # Klotz
	_kiste(Vector3(0, 1.2, 3.3), Vector3(2.3, 2.4, 0.3))     # Tafel
	tafel = Label3D.new()
	tafel.font = main.font_bold
	tafel.font_size = 28
	tafel.pixel_size = 0.004
	tafel.modulate = Color(0.25, 0.13, 0.05)
	tafel.outline_size = 0
	tafel.position = Vector3(0, 1.62, 3.15)
	tafel.rotation.y = PI
	node.add_child(tafel)
	var schild := Label3D.new()
	schild.font = main.font_bold
	schild.font_size = 40
	schild.pixel_size = 0.004
	schild.modulate = Color(0.25, 0.13, 0.05)
	schild.outline_size = 0
	schild.text = "HELFER-SCHULE"
	schild.position = Vector3(0, 2.22, 3.15)
	schild.rotation.y = PI
	node.add_child(schild)
	_platz()
	auffrischen()


func _kiste(pos: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	b.add_child(cs)
	node.add_child(b)


## Adrian: nichts soll ineinander buggen. Freie Seite neben dem Helfer-Markt suchen (wie die Upgrade-Bretter).
func _platz() -> void:
	var st: Node3D = main.station_nodes.get("huette")
	if st == null or node == null or main.stationen == null:
		return
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var box: AABB = main.stationen._aabb(st)
	var c := box.get_center()
	var best := 9999
	var wahl := []
	for abst in [3.6, 5.5, 7.5, 9.5]:
		for sd in [Vector3(box.end.x + abst, 0, c.z), Vector3(box.position.x - abst, 0, c.z), Vector3(c.x, 0, box.end.z + abst), Vector3(c.x, 0, box.position.z - abst)]:
			var raus: Vector3 = (sd - Vector3(c.x, 0, c.z)).normalized()
			for schub in [0.0, 4.0, -4.0, 7.0, -7.0]:
				var lokal: Vector3 = sd + raus.cross(Vector3.UP) * schub
				var gp: Vector3 = st.global_transform * lokal
				gp.y = st.global_position.y
				var weg: Vector3 = main._flat(gp - st.global_position).normalized()
				node.global_position = gp
				node.rotation = Vector3(0, atan2(weg.x, weg.z), 0)  # Eingang (lokal -Z) zeigt zum Markt
				var n: int = main.stationen._treffer(node, alle, PLATZ).size()
				if n < best:
					best = n
					wahl = [gp, node.rotation.y]
				if n == 0:
					break
			if best == 0:
				break
		if best == 0:
			break
	if not wahl.is_empty():
		node.global_position = wahl[0]
		node.rotation.y = wahl[1]


func mitte() -> Vector3:
	return node.global_position if node else Vector3.INF


func im_platz(pos: Vector3) -> bool:
	return node != null and main._flat(pos).distance_to(main._flat(node.global_position)) < RING_R + 0.3


## Trainingsplatz am Klotz: bis zu 4 Helfer gleichzeitig, rundherum
func _slot_pos(s: int) -> Vector3:
	var a := PI + (float(s % 4) - 1.5) * 0.7
	return node.global_transform * Vector3(sin(a) * 1.25, 0, cos(a) * 1.25)


func _process(delta: float) -> void:
	if main == null or not main.in_game or node == null:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 0.2) or (platziert == 1 and platz_t > 3.2):
		platziert += 1
		_platz()
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		auffrischen()


func auffrischen() -> void:
	if tafel:
		tafel.text = "Hier absetzen = Rang-Prüfung\nab Level 2 · 5 · 8 · 12 · 16"  # Update 106: Rang hängt nur am Level


# ================================================================ Training (Host)

## Aufgerufen von helfermarkt._absetzen, wenn der Helfer im Ring abgesetzt wird. true = er trainiert jetzt.
func start(i: int, s: int) -> bool:
	var hw: Array = main.prog.get("hw", [])
	if i >= hw.size() or node == null:
		return false
	var h: Dictionary = hw[i]
	var why := lock(h)
	var p := preis(h)
	if why == "" and main.money < p:
		why = "Zu wenig Geld: %s gebraucht" % main.fmt(p)
	if why != "":
		main._tell(s, why + ". Er wartet im Camp.")
		return false
	main.money -= p
	var belegt := {}
	for o in hw:
		if trainiert(o):
			belegt[int(o.get("tr_slot", 0))] = true
	var slot := 0
	while belegt.has(slot):
		slot += 1
	h.tr_slot = slot
	h.tr_end = Time.get_unix_time_from_system() + RANG_ZEIT[rang(h) + 1]
	h.erase("post")
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s trainiert für Rang %d (%s). Dauer: %d s." % [h.n, rang(h) + 1, RANG_NAME[rang(h) + 1], RANG_ZEIT[rang(h) + 1]])
	return true


## Host, pro Helfer in _workers_tick. true = trainiert (Arbeits-Logik überspringen)
func tick(k: int, w: Dictionary, h: Dictionary) -> bool:
	if not trainiert(h) or node == null:
		return false
	var sp := _slot_pos(int(h.get("tr_slot", 0)))
	var zu: Vector3 = main._flat(node.global_position - sp)
	w.pos = sp
	w.yaw = atan2(-zu.x, -zu.z)
	w.state = 9
	if Time.get_unix_time_from_system() < float(h.tr_end):
		return true
	h.rang = mini(MAX_RANG, rang(h) + 1)
	h.erase("tr_end")
	h.erase("tr_slot")
	h.mood = 100.0
	w.state = 0
	w.pos = sp - zu.normalized() * 2.0
	main.sync_prog.rpc(main.prog)
	rang_fx.rpc(k, int(h.rang))
	main._send_team(0, "%s ist jetzt %s! Rang %d: schneller und wird später müde." % [h.n, RANG_NAME[int(h.rang)], int(h.rang)])
	return true


func rest_s(h: Dictionary) -> int:
	return maxi(0, int(ceil(float(h.get("tr_end", 0.0)) - Time.get_unix_time_from_system())))


@rpc("authority", "call_local", "reliable")
func rang_fx(k: int, r: int) -> void:
	if headless or node == null:
		return
	var pos: Vector3 = node.global_position + Vector3(0, 1.4, 0)
	main.play_sfx("fanfare", pos, -4.0, 1.1)
	main.confetti_at(pos + Vector3(0, 0.8, 0))
	main.float_text(pos + Vector3(0, 1.6, 0), "%s  %s" % [RANG_NAME[clampi(r, 0, MAX_RANG)], "★".repeat(r)], TUCH[clampi(r, 0, MAX_RANG)], 80)
	if k < main.worker_vis.size():
		main.worker_vis[k].erase("gear_r")


# ================================================================ Ausrüstung am Helfer (alle)

## Je Rang: 1 Halstuch (Farbe = Rang), 2 + Werkzeuggurt, 5 goldene Axt auf dem Rücken. Passt sich der Helfer-Größe an.
func ausruesten(v: Dictionary, r: int) -> void:
	if int(v.get("gear_r", -1)) == r:
		return
	v.gear_r = r
	var n: Node3D = v.node
	var alt := n.get_node_or_null("Gear")
	if alt:
		alt.free()
	if r <= 0 or headless:
		return
	var body: MeshInstance3D = null
	for c in n.get_children():
		if c is MeshInstance3D and c.name != "arm" and c.name != "karre":
			body = c
			break
	if body == null:
		return
	var bb: AABB = body.get_aabb()
	var rad := minf(bb.size.x, bb.size.z) * 0.5 * 1.08
	var g := Node3D.new()
	g.name = "Gear"
	n.add_child(g)
	var cx := bb.get_center().x
	var cz := bb.get_center().z
	_teil(g, "Halstuch", Vector3(cx, bb.position.y + bb.size.y * 0.6, cz), rad * 0.85, TUCH[r])
	if r >= 2:
		_teil(g, "Gurt", Vector3(cx, bb.position.y + bb.size.y * 0.34, cz), rad, Color.WHITE)
	if r >= 5:
		_teil(g, "Rueckenaxt", Vector3(cx, bb.position.y + bb.size.y * 0.5, cz + rad * 0.3), rad * 1.4, Color.WHITE)


func _teil(g: Node3D, name: String, pos: Vector3, rad: float, farbe: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	mi.scale = Vector3(rad / 0.5, rad / 0.5, rad / 0.5)
	if farbe != Color.WHITE:
		var m := StandardMaterial3D.new()
		m.albedo_color = farbe
		m.roughness = 0.85
		mi.material_override = m
	g.add_child(mi)


## Prüf-Hilfe (--u97check): steckt etwas Fremdes im Übungsplatz?
func pruef() -> Array:
	if node == null:
		return []
	var out := []
	for z in main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ):
		var helfer := false
		for v in main.worker_vis:
			if v.node == z or v.node.is_ancestor_of(z):
				helfer = true
		if not helfer:
			out.append(z)
	return out
