extends Node
## Update 90 (Adrian: "wo sind die ganzen Stammkunden"): die Kunden der Schreinerei stehen als echte Figuren im Camp.
## Jeder offene Auftrag (main.prog.orders) = ein Kunde, der vom Platz zur Schreinerei laeuft und dort wartet.
## [E] beim Kunden gibt die Moebel ab (main.req_deliver). Erfuellt: Jubel, er traegt das Moebel weg.
## Grossauftrag: der Kunde kommt mit einem Lieferkarren, auf dem sich die gelieferten Moebel stapeln.
## Nur Darstellung beim Client; die Logik bleibt im Host (main.req_deliver / _ensure_orders).

var main: Node
var headless := false
const FIGUREN := preload("res://figuren.gd")
const GLB := "res://models/kunden.glb"  # art/kunden.py
const SPEED := 2.2
const SCHWUNG := preload("res://schwung.gd")
const REICH := 2.4
const SPRUECHE := [
	["Hallo Kindchen! Ich hätte so gern was Schönes für meine Stube.", "Mein Rücken freut sich über alles Gemütliche!", "Hast du auch genug gegessen?"],
	["Ahoi, Holzwurm! Mein Schiff braucht Nachschub.", "Ohne gutes Holz geht kein Kahn aufs Wasser!", "Salz in der Luft, Holz in der Hand!"],
	["Werter Holzfäller, nur das Edelste für mein Schloss.", "Ich zahle gut. Ich bin schließlich Baron.", "Ein Thron ohne Stil ist nur ein Stuhl."],
	["Guten Tag! Meine Klasse braucht neue Möbel.", "Hast du deine Hausaufgaben gemacht? Ich meine: das Holz?", "Ordnung ist das halbe Leben!"],
	["Manege frei! Der Zirkus braucht Requisiten!", "Hereinspaziert! Mit deinem Holz wird die Show riesig!", "Hopp, hopp, die Affen warten auf ihre Bühne!"],
	["Na, Kollege? Ich brauch was Stabiles für die Schmiede.", "Gutes Holz, gute Glut.", "Schlag kräftig zu, dann wird das was!"],
]

var figs := {}        # Schluessel -> {n: Node3D, mesh, k, i, big, ziel, weg[], zustand "kommt"/"wartet"/"geht", got, bubble, karren, ladung[]}
var acc := 0.0
var t0 := 0.0
var gegruesst := {}   # Schluessel -> true (Sprechblase einmal beim Naeherkommen)


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func _key(o: Dictionary, n: int) -> String:
	return "%d_%s_%s_%d" % [int(o.k), str(o.i), str(o.get("big", false)), n]


func _schrein() -> Vector3:
	return main.station_pos.get("schreinerei", main.LP.station("schreinerei"))


## Wartepunkte in einer Reihe vor der offenen Front der Schreinerei (Front = -Z der Station)
func _platz(slot: int, big: bool) -> Vector3:
	var sp: Vector3 = _schrein()
	var st = main.station_nodes.get("schreinerei")
	var vorn: Vector3 = -st.global_basis.z if st else main._flat(main.FIRE_POS - sp).normalized()
	vorn = main._flat(vorn).normalized()
	var side := vorn.cross(Vector3.UP)
	if big:
		return sp + vorn * 4.6 - side * 3.6
	return sp + vorn * 4.0 + side * ((slot - 1.0) * 1.6)


func _eingang() -> Array:
	var sp: Vector3 = _schrein()
	return main.lplan.strassenweg(sp)  # Update 132: Südtor, Südstraße, Ringgasse


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	t0 += delta
	acc += delta
	if acc > 0.5:
		acc = 0.0
		_abgleich()
	for key in figs.keys():
		_tick(key, figs[key], delta)


## Offene Auftraege mit den Figuren abgleichen: neue kommen, erledigte jubeln und gehen
func _abgleich() -> void:
	var orders: Array = main.prog.get("orders", []) if typeof(main.prog.get("orders")) == TYPE_ARRAY else []
	var da := {}
	var zaehl := {}
	var slot := 0
	for oi in orders.size():
		var o: Dictionary = orders[oi]
		var basis := "%d_%s_%s" % [int(o.k), str(o.i), str(o.get("big", false))]
		zaehl[basis] = int(zaehl.get(basis, 0)) + 1
		var key := _key(o, zaehl[basis])
		da[key] = true
		var big: bool = o.get("big", false)
		var ziel := _platz(slot, big)
		if not big:
			slot += 1
		if not figs.has(key):
			_neu(key, o, ziel)
		var f: Dictionary = figs[key]
		f.oi = oi
		f.n_soll = int(o.n)
		if f.zustand != "geht":
			f.ziel = ziel
		if int(o.got) > int(f.got):
			_geliefert(f, int(o.got) - int(f.got))
		f.got = int(o.got)
	for key in figs.keys():
		if not da.has(key) and not figs[key].zustand in ["jubel", "geht"]:
			_fertig(figs[key])


func _neu(key: String, o: Dictionary, ziel: Vector3) -> void:
	var n := Node3D.new()
	main.add_child(n)
	var k := int(o.k)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "Kunde%d" % k)
	n.add_child(mi)
	var beine: Array = FIGUREN.mit_beinen(mi, "Kunde%d" % k)
	var weg: Array = _eingang()
	n.position = weg[0]
	var lb: Label3D = main._label("", Vector3(0, 2.2, 0), n, 44)
	lb.visibility_range_end = 14.0
	lb.add_to_group("wname")
	var bub: Label3D = preload("res://sprechblasen.gd").neu(n, 2.75)
	var f := {"n": n, "mesh": mi, "k": k, "i": str(o.i), "big": bool(o.get("big", false)), "ziel": ziel, "weg": weg.slice(1),
		"zustand": "kommt", "got": int(o.got), "n_soll": int(o.n), "lb": lb, "bub": bub, "bub_t": 0.0, "hopp": 0.0,
		"karren": null, "ladung": [], "traegt": null, "oi": -1, "phase": randf() * TAU, "beine": beine}
	if f.big:
		var kr := MeshInstance3D.new()
		kr.mesh = main.glb_mesh(GLB, "Karren")
		kr.position = Vector3(0, 0, -1.4)  # vor dem Kunden, er schiebt ihn
		kr.rotation.y = PI / 2
		n.add_child(kr)
		f.karren = kr
		for g in mini(int(o.got), 12):
			_lade(f)
	if t0 < 6.0:  # beim Spielstart warten sie schon dort
		n.position = ziel
		f.weg = []
		f.zustand = "wartet"
	figs[key] = f
	main.laufregel.dazu(n, 1.4)
	_label_text(f)


func _label_text(f: Dictionary) -> void:
	var lv: int = main.kunde_lvl(f.k)
	var sterne := "" if lv <= 0 else " " + "★".repeat(mini(lv, 5))
	f.lb.text = "%s%s" % [main.KUNDEN[f.k].n, sterne]  # Wunsch steht in der Sprechblase und unten beim [E]


func _lade(f: Dictionary) -> void:
	if f.karren == null or f.ladung.size() >= 12:
		return
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "M_" + f.i)
	var j: int = f.ladung.size()
	m.position = Vector3(-0.5 + (j % 3) * 0.5, 0.65 + (j / 6) * 0.45, -0.3 + ((j / 3) % 2) * 0.6)
	m.scale = Vector3.ONE * 0.45
	m.rotation.y = randf_range(-0.4, 0.4)
	f.karren.add_child(m)
	f.ladung.append(m)


func _geliefert(f: Dictionary, n: int) -> void:
	f.hopp = 0.6
	main.chips(f.n.global_position + Vector3(0, 1.4, 0), main.KUNDEN[f.k].c, 14)
	main.play_sfx("coin", f.n.global_position, -4.0, 1.2)
	for i in n:
		_lade(f)


func _fertig(f: Dictionary) -> void:
	f.zustand = "jubel"
	f.jubel_t = 1.6
	f.got = f.n_soll
	_label_text(f)
	main.play_sfx("perfekt", f.n.global_position, -2.0, 1.0)
	for c in [main.KUNDEN[f.k].c, Color(1, 0.85, 0.3)]:
		main.chips(f.n.global_position + Vector3(0, 1.8, 0), c, 18)
	_sag(f, ["Wunderbar! Genau so hab ich mir das vorgestellt!", "Großartig! Ich komme wieder!", "Danke dir! Du bist der Beste!"].pick_random())
	if f.karren == null:  # traegt das Moebel vor sich her
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh(GLB, "M_" + f.i)
		m.position = Vector3(0, 0.75, -0.35)
		m.scale = Vector3.ONE * 0.55
		f.n.add_child(m)
		f.traegt = m


func _sag(f: Dictionary, txt: String) -> void:
	for g in figs.values():
		if g != f:
			g.bub.visible = false
			g.bub_t = 0.0
	f.bub.text = txt
	f.bub.visible = true
	f.bub_t = 4.5


func _tick(key: String, f: Dictionary, delta: float) -> void:
	var n: Node3D = f.n
	var lp = main.local_player
	var pp: Vector3 = lp.global_position if lp and is_instance_valid(lp) else Vector3.INF
	var lauf := false
	match f.zustand:
		"kommt", "wartet":
			var z: Vector3 = f.weg[0] if not f.weg.is_empty() else f.ziel
			if _laufe(f, z, delta):
				lauf = true
			elif not f.weg.is_empty():
				f.weg.pop_front()
				lauf = true
			else:
				f.zustand = "wartet"
		"jubel":
			f.jubel_t -= delta
			if f.jubel_t <= 0.0:
				f.zustand = "geht"
				var e: Array = _eingang()
				e.reverse()
				f.weg = e
		"geht":
			if f.weg.is_empty():
				n.queue_free()
				figs.erase(key)
				gegruesst.erase(key)
				return
			if not _laufe(f, f.weg[0], delta):
				f.weg.pop_front()
			lauf = true
	var nah: bool = pp != Vector3.INF and main._flat(pp).distance_to(main._flat(n.global_position)) < 6.0
	if f.zustand == "wartet":
		# schaut den Spieler an, sonst zur Schreinerei
		var blick: Vector3 = pp if nah else _schrein()
		var d: Vector3 = main._flat(blick - n.global_position)
		if d.length() > 0.1:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 4.0))
		if nah and not gegruesst.has(key) and not main.tutor.lf.voll():  # beim ersten Lernen spricht nur Lumi
			gegruesst[key] = true
			var nm: String = main.ITEMS[f.i].name if main.ITEMS.has(f.i) else f.i
			var hallo: String = main.funktionen.kundengeschichten.grund(f.k, f.i)  # Update 224: jeder sagt, warum er es braucht
			if main.kunde_lvl(f.k) >= 2 and lp:
				hallo = "Schön, dich wiederzusehen, %s! " % lp.player_name + hallo
			_sag(f, "%s\nIch hätte gern %d× %s." % [hallo, f.n_soll - f.got, nm])
		elif not nah and gegruesst.has(key) and f.bub_t <= 0.0:
			gegruesst.erase(key)  # beim naechsten Vorbeikommen wieder gruessen
	# Koerper: laufen wippt, warten atmet, liefern huepft, jubeln springt
	var ph: float = t0 * 2.0 + f.phase
	var y := 0.0
	var rz := 0.0
	# so schnell wie der Weg, sonst rutschen die Füße; kurze Beine trippeln
	var bein: float = maxf(f.beine[0].position.y, 0.25) if not f.beine.is_empty() else 0.5
	var gang: float = t0 * SCHWUNG.takt(SPEED, bein, 0.55, 1.3) + f.phase
	if lauf:
		y = -bein * (1.0 - cos(0.55 * sin(gang))) * 0.7   # rollt über das gerade Bein
		rz = sin(gang) * 0.07
	elif f.zustand == "jubel":
		y = absf(sin(f.jubel_t * 9.0)) * 0.45
	else:
		y = sin(ph) * 0.015
	if f.hopp > 0.0:
		f.hopp -= delta
		y += sin(f.hopp / 0.6 * PI) * 0.3
	FIGUREN.schritt(f.beine, gang, 0.55 if lauf else 0.0)
	f.mesh.rotation.x = lerpf(f.mesh.rotation.x, -0.07 if lauf else 0.0, minf(1.0, delta * 6.0))
	f.mesh.rotation.y = lerpf(f.mesh.rotation.y, sin(gang) * 0.09 if lauf else sin(ph * 0.31) * 0.08, minf(1.0, delta * 10.0))   # die Schultern gehen mit
	f.mesh.position.y = y
	f.mesh.rotation.z = rz
	f.mesh.scale = Vector3(1.0, 1.0 + sin(ph) * 0.01, 1.0)
	if f.bub_t > 0.0:
		f.bub_t -= delta
		f.bub.visible = f.bub_t > 0.0
	f.lb.visible = f.lb.visible and not f.bub.visible
	if int(t0 * 2.0) != int((t0 - delta) * 2.0):
		_label_text(f)


func _laufe(f: Dictionary, ziel: Vector3, delta: float) -> bool:
	var n: Node3D = f.n
	var d: Vector3 = main._flat(ziel - n.position)
	if d.length() < 0.15:
		return false
	n.position = main.lplan.geh(f, main._flat(n.position), main._flat(ziel), SPEED * delta, delta, true)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z) + main.wende, minf(1.0, delta * 8.0))
	return true


# ---------------------------------------------------------------- Interaktion

func target(pos: Vector3) -> Array:
	var best := ""
	var bd := REICH
	for key in figs:
		var f: Dictionary = figs[key]
		if f.zustand != "wartet" or f.oi < 0:
			continue
		var dd: float = main._flat(pos).distance_to(main._flat(f.n.global_position))
		if dd < bd:
			bd = dd
			best = key
	return [] if best == "" else ["kunde", best]


func prompt(t: Array) -> String:
	var f: Dictionary = figs.get(t[1], {})
	if f.is_empty():
		return ""
	var nm: String = main.ITEMS[f.i].name if main.ITEMS.has(f.i) else f.i
	var have := _habe(f.i)
	var fehlt: int = f.n_soll - f.got
	if have > 0:
		return "[E] %d× %s an %s geben" % [mini(have, fehlt), nm, main.KUNDEN[f.k].n]
	return "%s wünscht %d× %s. Bau es in der Schreinerei!" % [main.KUNDEN[f.k].n, fehlt, nm]


func use(t: Array) -> void:
	var f: Dictionary = figs.get(t[1], {})
	if f.is_empty():
		return
	if _habe(f.i) <= 0:
		_sag(f, SPRUECHE[f.k].pick_random() if randf() < 0.6 else "Hast du schon was für mich? Die Werkbank steht in der Schreinerei!")
		return
	main.req_deliver.rpc_id(1, int(f.oi), str(f.i))


func _habe(item: String) -> int:
	return int(main.my_inv.get(item, 0))


## Fuer die Anzeige oben rechts: wartet ein Kunde auf etwas, das ich schon dabei habe?
func wartet_auf_mich() -> Dictionary:
	for key in figs:
		var f: Dictionary = figs[key]
		if f.zustand == "wartet" and _habe(f.i) > 0:
			return f
	return {}
