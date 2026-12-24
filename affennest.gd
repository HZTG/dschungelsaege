extends "res://spaet_ereignis.gd"
## Zone 1, etwa ab Minute 16: der Dieb rennt mit seinem Holz nach Hause. Wer ihm folgt, findet im Bambus ein Nest mit einem Affenkind.
## Dazu am Waldweg Opas allererster Stumpf mit der Löffel-Axt, und ein Schildchen am ersten Stumpf dieser Welt.
## Der Host entscheidet. Stand: prog.nest {n: 1 = Holz liegt drin, w: Wert, z: Zone vom Holz, f: Finder}, prog.opastumpf: Finder, prog.stumpf1 {x, z, n: Name, d: Tag}

const Figuren := preload("res://figuren.gd")
const AB := 960.0            # Sekunden Spielzeit: vorher gibt es noch genug anderes zu lernen
const SCHILD_AB := 600.0
const WEIT := 130.0          # so weit rennt ein Dieb höchstens
const R := 2.6
const MIT := 60.0            # so nah am Nest zählt man als Mitjäger
const SICHT_ := 90.0
const GEHEIM := [Vector3(-28.5, 0, 352.9), Vector3(78.3, 0, 222.5), Vector3(16.0, 0, 174.6)]  # die beiden geheimen Orte der Zone 1 (ecken.gd) und ihre Figur (zonenleute.gd): die fragen uns, darum stehen sie hier fest
const OPA_SAGT := ["Sie wackelt nicht mal.", "Opa hat drei Tage gehackt. Mit einem Löffel!", "Fast! Nein. Doch nicht.", "Der Stumpf hält sie fest. Er ist wohl nachtragend."]
const KIND_SAGT := ["U-uh!", "Meins! Na gut, deins.", "Ich werde Holzfäller!", "Hack, hack, hack!"]

var orte := {}
var nodes := {}
var kind := {}
var takt_ := 0.0
var winkt := 0.0
var axt: Node3D
var saetze := {}             # was -> [Sprechblase, Restzeit]


func ort_(was: String) -> Dictionary:
	if orte.is_empty():
		var m: Array = sp._meiden(1)
		for c in sp.d.wald.kreise():
			m.append([c[0], float(c[1]) + 1.0])
		for g in GEHEIM:
			m.append([g, 11.0])
		for dz in sp.DINGE:
			if sp.zn(dz) <= 2:
				m.append([sp.ort(dz).p, float(sp.DINGE[dz][2]) + 2.0])
		var q: float = (main.ZR[0] + main.ZR[1]) * 0.5
		var hin: Vector3 = main._flat(main.station_pos.muehle - main.CENTER).normalized()
		# Das Nest liegt auf der Seite vom Sägebock (dort fängt man an): die Gegenseite ist gesperrt
		orte["nest"] = sp._suche(1, R, m + [[main._flat(main.CENTER) - hin * q, 1.75 * q - 25.0]])
		orte["opa"] = sp._suche(201, R, m + [[orte.nest.p, 60.0]])
	return orte[was]


func kreise() -> Array:
	return ["nest", "opa"].map(func(w): return [ort_(w).p, R + 0.6])


func punkt_(was: String, lokal: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, float(ort_(was).ry)), ort_(was).p) * lokal


func st() -> Dictionary:
	return main.prog.get("nest", {})


# ---------------------------------------------------------------- Der Dieb (Host, main._monkey_step)

## Soll der nächste Dieb zum Nest laufen?
func sucht() -> bool:
	return float(main.prog.get("spielzeit", 0.0)) >= AB and str(st().get("f", "")) == "" and int(st().get("n", 0)) == 0


func erreichbar(p: Vector3) -> bool:
	var weit: float = main._flat(p).distance_to(ort_("nest").p)
	return weit > 25.0 and weit < WEIT


## Er hat gerade etwas geklaut
func dieb(m: Dictionary) -> void:
	m["nest"] = m.zone == 1 and sucht() and erreichbar(m.pos)
	if not m.nest:
		return
	m.merge({"nest_t": 0.0, "nest_w": 0.0, "nest_v": 7.0}, true)
	if st().is_empty():
		main.prog["nest"] = {"n": 0, "f": ""}
		main.sync_prog.rpc(main.prog)
	main.notify.rpc("Der Affe rennt mit dem Holz nach Hause. Lauf ihm nach!")


## Er rennt heim und wartet kichernd, wenn keiner mehr hinterherkommt. false = benimmt sich wie jeder andere Affe
func heim(i: int, m: Dictionary, dt: float) -> bool:
	if not m.get("nest", false) or not m.hold:
		return false
	m.nest_t += dt
	if m.nest_t > 120.0:  # irgendwo hängen geblieben: Beute fallen lassen wie sonst auch
		m.nest = false
		m.timer = 0.0
		return false
	m.timer = 9.0
	var ziel_: Vector3 = main._flat(punkt_("nest", Vector3(0, 0, -1.9)))
	var nah_ := 1e9
	for p in main.players_node.get_children():
		nah_ = minf(nah_, main._flat(p.global_position).distance_to(m.pos))
	if m.pos.distance_to(ziel_) < 1.6:
		m.merge({"hold": false, "nest": false, "state": "wander", "cd": 60.0, "timer": 3.0}, true)
		main.prog["nest"] = {"n": 1, "f": "", "w": m.stolen, "z": m.get("stolen_zone", 0)}
		main.sync_prog.rpc(main.prog)
		if nah_ < 45.0:
			main.notify.rpc("Der Affe hat ein Nest im Bambus! Schau mal hinein.")
		return true
	m.nest_v = 9.0 if nah_ < 6.0 else 7.0
	m.target = ziel_
	if nah_ > 15.0 and m.nest_w < 25.0:
		if int(m.nest_w / 4.0) != int((m.nest_w + dt) / 4.0):
			main.monkey_fx.rpc(i, "kicher")
		m.nest_w += dt
		m.target = m.pos
	return true


# ---------------------------------------------------------------- Der erste Stumpf

## Host: ein Baum ist gefällt (funktionen.on_fell). Nur in Welten, die ihren Anfang noch vor sich hatten
func gefaellt(s: int, idx: int) -> void:
	if main.prog.has("stumpf1") or main.t_zone[idx] != 1 or not main.prog.has("anfang") or float(main.prog.get("spielzeit", 0.0)) > AB:
		return
	var p: Vector3 = main.tree_pos(idx)
	main.prog["stumpf1"] = {"x": p.x, "z": p.z, "n": main._pname(s), "d": Time.get_date_string_from_system()}


## Nummer des ersten Stumpfs, -1 = keiner (nach einem Update können die Nummern andere sein, der Ort bleibt)
func stumpf() -> int:
	var d: Dictionary = main.prog.get("stumpf1", {})
	if d.is_empty():
		return -1
	var p := Vector2(float(d.x), float(d.z))
	for i in main.chunk_trees.get(Vector2i(floori(p.x / main.CHUNK), floori(p.y / main.CHUNK)), PackedInt32Array()):
		if main.t_pos[i].distance_to(p) < 0.3 and main.t_state[i] == 1:
			return i
	return -1


func tag_text(tag: String) -> String:
	var t := tag.split("-")
	if t.size() != 3:
		return ""
	return "%d/%d/%s" % [int(t[1]), int(t[2]), t[0]] if int(main.cfg.sprache) == 1 else "%d.%d.%s" % [int(t[2]), int(t[1]), t[0]]


# ---------------------------------------------------------------- Bauen

func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null:
		return
	_bewegen(delta)
	takt_ -= delta
	if takt_ > 0.0:
		return
	takt_ = 0.7
	var lp: Vector3 = main._flat(main.local_player.global_position)
	var i := stumpf()
	var stellen := {"opa": ort_("opa").p}
	if not st().is_empty():
		stellen["nest"] = ort_("nest").p
	if i >= 0 and (nodes.has("schild") or float(main.prog.get("spielzeit", 0.0)) > SCHILD_AB):
		stellen["schild"] = main.tree_pos(i)
	for was in ["opa", "nest", "schild"]:
		var nahe: bool = stellen.has(was) and lp.distance_to(stellen[was]) < SICHT_
		if nahe and not nodes.has(was):
			nodes[was] = Node3D.new()
			main.add_child(nodes[was])
			if was == "schild":
				_schild(nodes[was], i)
			else:
				nodes[was].global_transform = Transform3D(Basis(Vector3.UP, float(ort_(was).ry)), ort_(was).p)
				call("_" + was, nodes[was])
		elif not nahe and nodes.has(was):
			nodes[was].queue_free()
			nodes.erase(was)
			saetze.erase(was)
			if was == "nest":
				kind = {}
	if nodes.has("nest"):
		nodes.nest.get_node("Holz").visible = int(st().get("n", 0)) > 0
		an(nodes.nest.get_node("Glanz"), str(st().get("f", "")) == "")
	if nodes.has("opa"):
		an(nodes.opa.get_node("Glanz"), not main.prog.has("opastumpf"))


func _teil(n: Node3D, glb: String, mesh: String, pos: Vector3, dreh := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/%s.glb" % glb, mesh)
	mi.position = pos
	mi.rotation = dreh
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = SICHT_
	n.add_child(mi)
	return mi


func _glanz(n: Node3D, h: float) -> void:
	staub(Vector3(0, h, 0), Color(1.0, 0.9, 0.5), 6, 1.8, Vector3(0, 0.6, 0), 0.8, 0.05, 0.0, n).name = "Glanz"


func _nest(n: Node3D) -> void:
	_teil(n, "letzte", "MNest", Vector3.ZERO, Vector3.ZERO, 1.35).material_override = main.zonen.blick_stoff
	_teil(n, "winter", "Sitzstamm", Vector3(-0.1, 0.74, 0.5), Vector3(0, 0.3, 0.1), 0.8).name = "Holz"
	_teil(n, "tiefe", "Zfund_socke", Vector3(1.0, 0.72, 0.5), Vector3(0, -0.6, 0.2), 0.8)
	_teil(n, "tiefe", "Zfund_loeffel", Vector3(-1.05, 0.66, 0.35), Vector3(0.1, 0.5, 0.25), 0.8)
	_teil(n, "tiefe", "Zfund_wecker", Vector3(0.75, 0.6, 0.95), Vector3(0, 2.6, 0), 0.7)
	kind = Figuren.bauen(main, n, "affe", Vector3(0.1, 0.55, -0.35))
	(kind.n as Node3D).scale = Vector3.ONE * 0.55
	var h := MeshInstance3D.new()
	h.mesh = main.glb_mesh("res://models/affendorf.glb", "BabyMuetze")
	h.position = Vector3(0, 0.4, 0)
	h.scale = Vector3.ONE * 1.35
	(kind.kopf as Node3D).add_child(h)
	_teil(kind.arm_r, "funde", "Fund_loeffel", kind.hand, Vector3(1.5, 0, 0), 0.9)  # seine erste eigene Axt
	rohr(1.35, 0.55, Vector3.ZERO, n)
	_glanz(n, 1.2)


func _opa(n: Node3D) -> void:
	_teil(n, "platz", "Stumpf", Vector3.ZERO, Vector3(0, 0.4, 0), 1.35)
	axt = Node3D.new()  # der Drehpunkt sitzt dort, wo der Löffel im Holz steckt
	axt.position = Vector3(0.1, 0.9, 0)
	n.add_child(axt)
	var dreh := Vector3(PI - 0.4, 0, 0.3)
	_teil(axt, "runden", "SuppeLoeffel", Basis.from_euler(dreh) * Vector3(0, -1.55, 0), dreh, 0.55).material_override = main.zonen.blick_stoff
	sp.d.schild("OPA\n3 TAGE", n, Vector3(0, 0.55, -1.24), 60, Color(0.98, 0.9, 0.7), PI)
	rohr(1.15, 1.0, Vector3.ZERO, n)
	_glanz(n, 1.5)


func _schild(n: Node3D, i: int) -> void:
	var p: Vector3 = main.tree_pos(i)
	var raus: Vector3 = main._flat(p - main.CENTER).normalized()
	var o := Vector3.ZERO
	for w in [1.57, -1.57, 1.0, -1.0, 2.2, -2.2]:  # neben dem Stumpf, wo kein anderer Baum steht
		o = p + raus.rotated(Vector3.UP, w) * (main.tree_r(i) + 0.75)
		if not main._tree_near(o, 0.7):
			break
	o.y = main._ground_y(o, 0.0)
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(raus.x, raus.z)), o)
	for b in [[Vector3(0.11, 1.1, 0.09), 0.5, Color(0.45, 0.3, 0.17)], [Vector3(1.3, 0.66, 0.07), 1.1, Color(0.86, 0.66, 0.4)]]:  # Pfosten, Brett
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		var m := StandardMaterial3D.new()
		m.albedo_color = b[2]
		m.albedo_texture = load("res://textures/mix_holz_glatt.png")
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		bm.material = m
		mi.mesh = bm
		mi.position.y = b[1]
		mi.position.z = 0.05 if b[1] < 1.0 else 0.0
		mi.visibility_range_end = SICHT_
		n.add_child(mi)
	var d: Dictionary = main.prog.stumpf1
	var l: Label3D = sp.d.schild("%s\n%s\n%s" % [tr("Hier fing alles an"), d.n, tag_text(str(d.d))], n, Vector3(0, 1.1, -0.04), 32, Color(0.26, 0.14, 0.06), PI)
	l.set_meta("schrift_frei", true)


func _bewegen(delta: float) -> void:
	winkt = maxf(0.0, winkt - delta)
	for w in saetze:
		if saetze[w][1] > 0.0:
			saetze[w][1] -= delta
			(saetze[w][0] as Label3D).visible = saetze[w][1] > 0.0
	if kind.is_empty() or not is_instance_valid(kind.n):
		return
	uhr += delta
	if winkt > 0.0:
		kind.arm_l.rotation.x = 2.6
		kind.arm_l.rotation.z = 0.5 * sin(uhr * 11.0)
	else:
		kind.arm_l.rotation = Vector3.ZERO
	# Bis man es findet, döst es. Danach übt es Holzfällen
	var wach: bool = str(st().get("f", "")) != ""
	kind.arm_r.rotation.x = (1.2 + 0.9 * absf(sin(uhr * 2.4))) if wach else 0.3
	kind.kopf.rotation.x = 0.0 if wach else -0.35 + 0.06 * sin(uhr * 1.4)


func _sagt(was: String, t: String, h: float) -> void:
	if headless or not nodes.has(was):
		return
	if not saetze.has(was):
		saetze[was] = [main.funktionen.blase(nodes[was], h), 0.0]
	saetze[was][0].text = t
	saetze[was][0].visible = true
	saetze[was][1] = 3.5


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if nodes.has("nest") and int(st().get("n", 0)) + str(st().get("f", "")).length() > 0 and schaut(ort_("nest").p + Vector3(0, 0.9, 0), 3.4, 0.72):
		return ["nest"]
	if nodes.has("opa") and schaut(ort_("opa").p + Vector3(0, 1.1, 0), 3.2, 0.72):
		return ["opa"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "opa":
		return "[E] An der Löffel-Axt ziehen"
	return "[E] Ins Nest schauen" if str(st().get("f", "")) == "" else "[E] Dem Affenkind winken"


func use(t: Array) -> void:
	bitte_.rpc_id(1, t[0])


@rpc("any_peer", "call_local", "reliable")
func bitte_(was: String) -> void:
	if not multiplayer.is_server() or not was in ["nest", "opa"]:
		return
	var s: int = main._sender()
	if not bei(s, ort_(was).p, 6.0):
		return
	var neu := false
	if was == "opa":
		neu = not main.prog.has("opastumpf")
		if neu:
			main.prog["opastumpf"] = main._pname(s)
			_lohn(12.0, "%s hat Opas allerersten Stumpf gefunden! +%s Geld", s)
	elif str(st().get("f", "")) == "":
		if int(st().get("n", 0)) == 0:
			return
		neu = true
		main._server_spawn_drop(main._flat(punkt_("nest", Vector3(1.2, 0, -2.4))), "holz", float(st().get("w", 10.0)), int(st().get("z", 0)))
		main.prog["nest"] = {"n": 0, "f": main._pname(s)}
		for p in main.players_node.get_children():  # wer mitgejagt hat, bekommt auch welche
			if p.peer_id == s or main._flat(p.global_position).distance_to(ort_("nest").p) < MIT:
				main._give(p.peer_id, "banane", 3)
		_lohn(20.0, "%s hat das Affennest gefunden! Zum Dank gibt es drei Bananen für jeden, der dabei ist. +%s Geld", s)
	elif st().f != "":
		sp.lohn(s, 201, _heute_wert(), "banane", 1, 1, "Das Affenkind hat eine Banane für dich aufgehoben.")
	fx_.rpc(was, neu, randi())


## Was ein Stamm der offenen Zone gegen einen aus Zone 1 wert ist: spät im Spiel stand sonst "+<0.01 Geld" da
func _heute_wert() -> float:
	return main.zone_value(maxi(1, main.unlocked_zone)) / main.zone_value(1)


func _lohn(mal: float, satz: String, s: int) -> void:
	var g: float = mal * _heute_wert() * main.zone_value(1) * main.mill_mult()
	print("MP affennest.gd:339 ", main.money)
	main.money += g
	main.sync_prog.rpc(main.prog)
	main._send_team(0, satz % [main._pname(s), main.fmt(g)])


@rpc("authority", "call_local", "reliable")
func fx_(was: String, neu: bool, z_: int) -> void:
	if was == "nest":
		winkt = 3.0
		_sagt("nest", KIND_SAGT[1 if neu else z_ % KIND_SAGT.size()], 1.9)
		ton("kicher", ort_("nest").p, -4.0, 1.7)
		return
	_sagt("opa", OPA_SAGT[1 if neu else z_ % OPA_SAGT.size()], 2.9)
	ton("creak", ort_("opa").p, -2.0, 1.2)
	if nodes.has("opa") and is_instance_valid(axt):
		var tw := axt.create_tween()
		for w in [0.13, -0.1, 0.07, -0.04, 0.0]:
			tw.tween_property(axt, "rotation:z", w, 0.09)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for w in ["nest", "opa"]:
		var o := ort_(w)
		if o.is_empty() or main.zone_at(o.p) != 1 or float(o.frei) < 0.0 or main._on_trail(o.p, R + 1.0) or not sp.eigen_frei_halten(o.p):
			f.append("affennest ort %s %s" % [w, str(o)])
		if main._flat(main.funktionen.zonenleute.ort(1).p).distance_to(o.p) < R + 6.0:
			f.append("affennest figur zu nah an " + w)
		for p in main.t_pos:
			if p.distance_to(Vector2(o.p.x, o.p.z)) < R:
				f.append("affennest baum in " + w)
				break
	var merk := {}
	for k in ["nest", "opastumpf", "stumpf1", "anfang", "spielzeit", "tag_limit"]:
		merk[k] = main.prog.get(k)
		main.prog.erase(k)
	var lp = main.local_player
	var alt := [lp.global_position, main.money, main.inv.duplicate(true), main.monkeys[0].duplicate()]
	var m: Dictionary = main.monkeys[0]
	var start: Vector3 = main._flat(punkt_("nest", Vector3(0, 0, -7.0)))
	var a: float = atan2(start.z - main.CENTER.z, start.x - main.CENTER.x)
	start = main._at_q(a + 0.55, 87.0)
	m.merge({"zone": 1, "state": "flee", "hold": true, "pos": start, "stolen": 7.0, "stolen_zone": 1, "flee_from": start}, true)
	main.prog["spielzeit"] = AB - 5.0
	dieb(m)
	if m.nest or not st().is_empty():
		f.append("affennest zu früh")
	main.prog["spielzeit"] = AB + 5.0
	dieb(m)
	if not m.nest or st().is_empty():
		f.append("affennest kein dieb %s" % [start.distance_to(ort_("nest").p)])
	bitte_("nest")
	lp.global_position = start
	var n := 0
	while m.hold and n < 2400:
		lp.global_position = m.pos + Vector3(0, 0.5, 3.0)
		main._monkey_step(0, 0.05)
		n += 1
	if int(st().get("n", 0)) != 1 or m.pos.distance_to(ort_("nest").p) > 5.0:
		f.append("affennest nicht daheim nach %d, noch %.1f m, %s" % [n, m.pos.distance_to(ort_("nest").p), str(st())])
	lp.global_position = ort_("nest").p + Vector3(0, 0.5, 0)
	bitte_("nest")
	if str(st().get("f", "")) == "" or sucht():
		f.append("affennest nicht gefunden %s" % str(st()))
	bitte_("opa")
	if main.prog.has("opastumpf"):
		f.append("opas stumpf von weitem")
	lp.global_position = ort_("opa").p + Vector3(0, 0.5, 0)
	var g: float = main.money
	bitte_("opa")
	bitte_("opa")
	if not main.prog.has("opastumpf") or not is_equal_approx(main.money - g, 12.0 * main.zone_value(maxi(1, main.unlocked_zone)) * main.mill_mult()):
		f.append("opas stumpf lohn %s" % (main.money - g))
	var b: int = main.t_zone.find(1)
	var war: int = main.t_state[b]
	main.prog["spielzeit"] = 60.0
	gefaellt(1, b)
	var ohne: bool = main.prog.has("stumpf1")
	main.prog["anfang"] = {"da": [], "offen": true}
	gefaellt(1, b)
	main.t_state[b] = 1
	var da_: int = stumpf()
	main.t_state[b] = 0
	if ohne or da_ != b or stumpf() != -1 or tag_text(main.prog.stumpf1.d) == "":
		f.append("erster stumpf %s" % [[ohne, da_, b]])
	main.t_state[b] = war
	for k in merk:
		if merk[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[k]
	lp.global_position = alt[0]
	print("MP affennest.gd:433 ", main.money)
	main.money = alt[1]
	main.inv = alt[2]
	m.merge(alt[3], true)
	m["nest"] = false
	return f


## --nestbild: Kontrollbilder
func posen() -> void:
	var hin := func(was: String, von: Vector3, nach: Vector3) -> void:
		main.day_time = 0.42
		main.open_overlay("")
		main._pose(punkt_(was, von), punkt_(was, nach), -0.12)
		main.zonen.sofort(ort_(was).p)
		main.meld.set_process(false)
		if main.meld.karte:
			main.meld.karte.visible = false
		takt_ = 0.0
		await get_tree().create_timer(1.6).timeout
	main.prog["anfang"] = {"da": [], "offen": true}
	main.shot_posen.append(["nest_voll", func():
		main.prog["nest"] = {"n": 1, "f": "", "w": 7.0, "z": 1}
		await hin.call("nest", Vector3(1.4, 0, -4.6), Vector3(0, 0.8, 0))])
	main.shot_posen.append(["nest_gefunden", func():
		main.prog["nest"] = {"n": 0, "f": "Fritz"}
		await hin.call("nest", Vector3(-0.8, 0, -3.6), Vector3(0, 0.8, 0))
		fx_("nest", true, 0)
		await get_tree().create_timer(0.4).timeout])
	main.shot_posen.append(["nest_weg", func(): await hin.call("nest", Vector3(2.0, 0, -9.0), Vector3(0, 0.8, 0))])
	main.shot_posen.append(["nest_opa", func():
		await hin.call("opa", Vector3(-0.6, 0, -3.4), Vector3(0, 0.9, 0))
		fx_("opa", true, 0)
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["nest_opa_weg", func(): await hin.call("opa", Vector3(-2.0, 0, -9.0), Vector3(0, 0.9, 0))])
	main.shot_posen.append(["nest_schild", func():
		var i: int = main.anfang.erster_baum()
		main.prog["spielzeit"] = 60.0
		main.prog.erase("stumpf1")
		main.set_tree_states(PackedInt32Array([i]), 1)
		gefaellt(1, i)
		main.prog["spielzeit"] = 700.0
		var p: Vector3 = main.tree_pos(i)
		var raus: Vector3 = main._flat(p - main.CENTER).normalized()
		main._pose(p - raus * 3.0, p + Vector3(0, 0.8, 0), -0.12)
		takt_ = 0.0
		await get_tree().create_timer(1.6).timeout
		var sch: Vector3 = nodes.schild.global_position
		main._pose(sch - raus * 2.8 + (p - sch) * 0.4, sch + (p - sch) * 0.3 + Vector3(0, 0.8, 0), -0.1)
		await get_tree().create_timer(0.8).timeout])
