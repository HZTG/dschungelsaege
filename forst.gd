extends Node
## Update 121 Eigener Forst (C-Liste): rechts neben jedem Holzfäller-Haus liegen 6 Beete.
## - [E] auf ein leeres Beet: Setzling pflanzen (kostet etwas Geld). Ein Pflanz-Schildchen zeigt, wie weit er ist.
## - Gießkanne am Wasserfass füllen ([E], 4 Güsse), dann [E] aufs Beet: gießen. Bäume wachsen NUR, solange die Erde nass ist (5 Min.).
##   Gießen darf jeder (Freunde helfen), pflanzen und fällen nur der Besitzer.
## - Zaun ums Gatter (aus 20 Holz vom eigenen Stapel): Bäume wachsen 50 % schneller, mit Schild "Forst von ...".
## - Setzling -> Jungbaum -> Baum -> Alter Baum -> Prachtbaum. Ab "Baum" fällt man ihn mit der Axt (im Takt hauen zählt!),
##   je älter, desto mehr Stämme und desto besser die Holz-Güte (guete.gd). Danach bleibt ein Stumpf, dort pflanzt man neu.
## Daten: main.prog.forst {Name: {z: Zaun, b: [[stufe (-1 leer, 0..4, 5 Stumpf), wachs-Sekunden, nass_bis (Unix)] x6]}}.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/haus.glb"
const FORST := Vector3(3.2, 0, 0.6)
const BEETE := [Vector3(-1.4, 0, -2.5), Vector3(1.4, 0, -2.5), Vector3(-1.4, 0, 0.0), Vector3(1.4, 0, 0.0), Vector3(-1.4, 0, 2.5), Vector3(1.4, 0, 2.5)]
const FASS := Vector3(5.3, 0, -4.1)
const KANNE := Vector3(4.3, 0, -4.1)
const PFLOCK := Vector3(-0.55, 0, -1.08)  # relativ zum Beet, vorn
const NAMEN := ["Setzling", "Jungbaum", "Baum", "Alter Baum", "Prachtbaum"]
const MESH := ["ForstSetzling", "ForstJung", "ForstBaum", "ForstAlt", "ForstPracht"]
const SKALA := [1.0, 1.0, 0.85, 0.85, 0.88]
const ZEIT := [150.0, 240.0, 360.0, 540.0]   # nasse Sekunden bis zur nächsten Stufe
const NASS := 300.0
const ZAUN_MULT := 1.5
const ZAUN_HOLZ := 20
const KANNE_GUESSE := 4
const DREH := [0.0, PI * 0.5, PI, PI * 1.5, PI * 0.5, 0.0]
const STAEMME := [0, 0, 3, 4, 6]
const WERT := [0.0, 0.0, 1.0, 1.3, 1.8]
const ALTER := [0.0, 0.0, 0.45, 0.75, 1.0]
const HP := [0.0, 0.0, 2.0, 3.0, 4.0]
const STAMM_R := [0.1, 0.12, 0.3, 0.35, 0.4]
const STAMM_H := [0.5, 1.6, 2.6, 3.0, 3.6]

var beete: Array = []   # je Grundstück: {node, zaun, zaun_l, beete: [{node, erde, baum, body, cs, schild, st}]}
var hp := {}            # id -> hp (Host echt, Client aus forst_fx)
var kannen := {}        # Host: peer -> Güsse
var meine_kanne := 0
var acc := 0.0
var sync_acc := 0.0
var wachs_acc := 0.0
var dirty := false
var sig := ""
var ziel: Array = []


func preis() -> float:
	return main.zone_value(main.unlocked_zone) * 25.0


func daten(name: String) -> Dictionary:
	var d: Dictionary = main.prog.get("forst", {}).get(name, {})
	if d.is_empty():
		var b := []
		for k in BEETE.size():
			b.append([-1, 0.0, 0.0])
		d = {"z": false, "b": b}
	return d


func _setzen(name: String, d: Dictionary) -> void:
	var alle: Dictionary = main.prog.get("forst", {})
	alle[name] = d
	main.prog["forst"] = alle


func beet(name: String, b: int) -> Array:
	return daten(name).b[b]


func nass(name: String, b: int) -> bool:
	return float(beet(name, b)[2]) > Time.get_unix_time_from_system()


func max_hp(st: int) -> float:
	return main.zone_hp(main.unlocked_zone) * HP[clampi(st, 0, 4)]


# ---------------------------------------------------------------- Host-Logik

## Host: Bäume wachsen, solange die Erde nass ist
func wachsen(dt: float) -> void:
	var jetzt := Time.get_unix_time_from_system()
	var alle: Dictionary = main.prog.get("forst", {})
	for name in alle:
		var d: Dictionary = alle[name]
		for b in d.b:
			var st := int(b[0])
			if st < 0 or st > 3 or float(b[2]) <= jetzt:
				continue
			b[1] = float(b[1]) + dt * (ZAUN_MULT if bool(d.get("z", false)) else 1.0)
			dirty = true
			if float(b[1]) >= ZEIT[st]:
				b[0] = st + 1
				b[1] = 0.0
				sync_acc = 0.0  # neue Stufe gleich zeigen
				if st + 1 == 4:
					main._send_team(0, "Im Forst von %s steht jetzt ein Prachtbaum!" % name)


func pflanzen(name: String, b: int) -> String:
	var d := daten(name).duplicate(true)
	var st := int(d.b[b][0])
	if st >= 0 and st != 5:
		return "Hier wächst schon etwas."
	if main.money < preis():
		return "Ein Setzling kostet %s." % main.fmt(preis())
	main.money -= preis()
	d.b[b] = [0, 0.0, 0.0]
	_setzen(name, d)
	return ""


func giessen(peer: int, name: String, b: int) -> String:
	var d := daten(name).duplicate(true)
	var st := int(d.b[b][0])
	if st < 0 or st > 3:
		return "Hier muss man nicht gießen."
	if int(kannen.get(peer, 0)) <= 0:
		return "Deine Gießkanne ist leer. Füll sie am Wasserfass!"
	kannen[peer] = int(kannen[peer]) - 1
	d.b[b][2] = Time.get_unix_time_from_system() + NASS
	_setzen(name, d)
	return ""


## Host: Baum ist gefallen. Gibt die Güten der Stämme zurück.
func faellen(peer: int, name: String, b: int, wo: Vector3) -> Array:
	var d := daten(name).duplicate(true)
	var st := int(d.b[b][0])
	if st < 2 or st > 4:
		return []
	var id := index_von(name) * 10 + b
	var qs: Array = main.guete.wuerfe(peer, "f%d" % id, ALTER[st], STAEMME[st], wo + Vector3(0, 2.0, 0))
	for q in qs:
		var a := randf() * TAU
		main._server_spawn_drop(wo + Vector3(cos(a), 0, sin(a)) * randf_range(1.2, 2.4), "holz", main.zone_value(main.unlocked_zone) * WERT[st] * main.guete.MULT[q], main.unlocked_zone, q)
	d.b[b] = [5, 0.0, 0.0]
	_setzen(name, d)
	hp.erase(id)
	return qs


func index_von(name: String) -> int:
	return main.haus.index_von(name)


@rpc("any_peer", "call_local", "reliable")
func req_aktion(art: String, i: int, b: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= beete.size():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var name: String = main.haus.grund[i].name
	if p == null or name == "" or main._flat(p.global_position).distance_to(main._flat(_welt(i, Vector3.ZERO))) > 9.0:
		return
	var mein: bool = main._pname(s) == name
	var err := ""
	match art:
		"fass":
			kannen[s] = KANNE_GUESSE
			kanne_set.rpc_id(s, KANNE_GUESSE) if s != 1 else kanne_set(KANNE_GUESSE)
			aktion_fx.rpc(i, b, "fass")
			return
		"pflanzen":
			err = pflanzen(name, b) if mein else "Pflanzen darf nur %s." % name
		"giessen":
			err = giessen(s, name, b)
			if err == "":
				kanne_set.rpc_id(s, int(kannen[s])) if s != 1 else kanne_set(int(kannen[s]))
				if not mein:
					main._tell(s, "Danke! Du hast im Forst von %s gegossen." % name)
		"zaun":
			if not mein:
				return
			var hd: Dictionary = main.haus.daten(name).duplicate(true)
			if float(hd.get("holz", 0.0)) < ZAUN_HOLZ:
				err = "Der Zaun braucht %d Holz von deinem Holzstapel (da sind %d)." % [ZAUN_HOLZ, int(hd.get("holz", 0.0))]
			else:
				hd.holz = float(hd.holz) - ZAUN_HOLZ
				main.haus._setzen(name, hd)
				var d := daten(name).duplicate(true)
				d.z = true
				_setzen(name, d)
		_:
			return
	if err != "":
		main._tell(s, err)
		return
	main.sync_prog.rpc(main.prog)
	aktion_fx.rpc(i, b, art)


@rpc("authority", "call_local", "reliable")
func kanne_set(n: int) -> void:
	meine_kanne = n


@rpc("any_peer", "call_local", "reliable")
func req_hack(id: int, crit: bool, perfekt: bool) -> void:
	var i := id / 10
	var b := id % 10
	if not multiplayer.is_server() or i < 0 or i >= beete.size() or b >= BEETE.size():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var name: String = main.haus.grund[i].name
	if p == null or name == "" or main._pname(s) != name:
		return
	var st := int(beet(name, b)[0])
	var wo := _welt(i, FORST + BEETE[b])
	if st < 2 or st > 4 or main._flat(p.global_position).distance_to(main._flat(wo)) > STAMM_R[st] + 5.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(main.last_hit.get(s, 0)) < main.tool_cd() * 700.0:
		return
	main.last_hit[s] = now
	main.guete.schlag("f%d" % id, perfekt)
	var dmg: float = main.tool_dmg_fuer(s) * (1.0 + 0.05 * main.ps(s, "kraft")) * (1.25 if main._srv_buff(s, "scharf") else 1.0) * (2.0 if main._srv_buff(s, "power") else 1.0) * (main.crit_mult() if crit else 1.0) * (main.PERFECT_MULT if perfekt else 1.0)
	hp[id] = maxf(0.0, float(hp.get(id, max_hp(st))) - dmg)
	if hp[id] > 0.0:
		forst_fx.rpc(id, hp[id], false)
		return
	var dir: Vector3 = main._flat(wo) - main._flat(p.global_position)
	forst_fx.rpc(id, 0.0, true, dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD)
	var qs := faellen(s, name, b, wo)
	main._stat(s, "baeume", 1)
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Dein %s ist gefallen: %d Stämme. Pflanz einen neuen Setzling!" % [NAMEN[st], qs.size()])


@rpc("authority", "call_local", "reliable")
func forst_fx(id: int, h: float, gefallen: bool, dir := Vector3.FORWARD) -> void:
	hp[id] = h
	var i := id / 10
	var b := id % 10
	if headless or i >= beete.size() or b >= BEETE.size():
		return
	var e: Dictionary = beete[i].beete[b]
	var baum: Node3D = e.baum
	if baum == null or not is_instance_valid(baum):
		return
	if not gefallen:
		var tw := baum.create_tween()
		tw.tween_property(baum, "rotation:z", 0.04, 0.05)
		tw.tween_property(baum, "rotation:z", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)
		return
	e.baum = null  # der neue Stumpf kommt mit dem nächsten Auffrischen, dieser kippt um
	baum.reparent(main)
	main.hg.ton.spiel("hk_krach_0", baum.global_position, -3.0, 1.0)
	var achse: Vector3 = Vector3.UP.cross(dir).normalized()
	var b0: Basis = baum.global_basis
	var tw := baum.create_tween()
	tw.tween_method(func(t: float): baum.global_basis = Basis(achse, t * PI * 0.5) * b0, 0.0, 1.0, 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		main.hg.aufprall(baum.global_position, dir, 5.0, 0.5, 1, Color(0.4, 0.6, 0.25)))
	tw.tween_interval(0.6)
	tw.tween_callback(baum.queue_free)


@rpc("authority", "call_local", "unreliable")
func aktion_fx(i: int, b: int, art: String) -> void:
	sig = ""
	if headless or i >= beete.size():
		return
	match art:
		"fass":
			main.play_sfx("fass", _welt(i, FASS), -2.0, 1.2)
		"pflanzen":
			var wo := _welt(i, FORST + BEETE[b])
			main.chips(wo + Vector3(0, 0.3, 0), Color(0.36, 0.24, 0.14), 12)
			main.play_sfx("erde", wo, -8.0, 1.1)
		"giessen":
			_giess_anim(i, b)
		"zaun":
			main.chips(_welt(i, FORST + Vector3(0, 0.8, -4.0)), Color(0.75, 0.55, 0.32), 20)
			main.play_sfx("fanfare", _welt(i, FORST), -6.0, 1.1)


## Gießkanne schwebt übers Beet, kippt und es regnet Tropfen
func _giess_anim(i: int, b: int) -> void:
	var wo := _welt(i, FORST + BEETE[b])
	var k := MeshInstance3D.new()
	k.mesh = main.glb_mesh(GLB, "ForstKanne")
	main.add_child(k)
	k.global_position = wo + Vector3(-0.5, 1.2, 0)
	var tr := CPUParticles3D.new()
	tr.amount = 24
	tr.lifetime = 0.5
	tr.one_shot = false
	tr.mesh = SphereMesh.new()
	(tr.mesh as SphereMesh).radius = 0.03
	(tr.mesh as SphereMesh).height = 0.06
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.45, 0.7, 0.95)
	tr.material_override = wm
	tr.direction = Vector3(0.3, -1, 0)
	tr.spread = 15.0
	tr.initial_velocity_min = 1.0
	tr.initial_velocity_max = 1.6
	tr.position = Vector3(0.38, 0.33, 0)
	tr.emitting = false
	k.add_child(tr)
	var tw := k.create_tween()
	tw.tween_property(k, "rotation:z", -0.7, 0.35)
	tw.tween_callback(func():
		tr.emitting = true
		main.play_sfx("spritz", wo, -4.0, 1.2))
	tw.tween_interval(1.4)
	tw.tween_callback(func(): tr.emitting = false)
	tw.tween_property(k, "rotation:z", 0.0, 0.3)
	tw.tween_property(k, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(k.queue_free)


# ---------------------------------------------------------------- Aufbau (haus.bauen ruft das)

func _welt(i: int, lokal: Vector3) -> Vector3:
	return (main.haus.grund[i].node as Node3D).global_transform * lokal


func _mi(parent: Node3D, mesh: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = pos
	parent.add_child(mi)
	return mi


func bauen() -> void:
	for g in main.haus.grund:
		var n := Node3D.new()
		n.position = FORST
		(g.node as Node3D).add_child(n)
		var gn: Node3D = g.node
		_mi(gn, "ForstFass", FASS)
		_mi(gn, "ForstKanne", KANNE)
		var body := StaticBody3D.new()
		gn.add_child(body)
		main.haus._box(body, Vector3(0.9, 0.9, 0.9), FASS + Vector3(0, 0.45, 0))
		var zaun := Node3D.new()
		n.add_child(zaun)
		var zl := Label3D.new()
		zl.font = main.font_bold
		zl.font_size = 26
		zl.pixel_size = 0.0045
		zl.modulate = Color(0.25, 0.14, 0.05)
		zl.outline_size = 0
		zl.position = Vector3(0, 1.62, -4.1)
		zl.rotation.y = PI
		zaun.add_child(zl)
		var eb := []
		for b in BEETE.size():
			var bn := Node3D.new()
			bn.position = BEETE[b]
			n.add_child(bn)
			var pf := _mi(bn, "ForstPflock", PFLOCK)
			var l := Label3D.new()
			l.font = main.font_bold
			l.font_size = 16
			l.pixel_size = 0.0035
			l.modulate = Color(0.25, 0.14, 0.05)
			l.outline_size = 0
			l.position = Vector3(0, 0.42, -0.05)
			l.rotation.y = PI
			l.visibility_range_end = 12.0
			pf.add_child(l)
			var sb := StaticBody3D.new()
			sb.set_meta("forst_id", beete.size() * 10 + b)
			var cs := CollisionShape3D.new()
			cs.shape = CylinderShape3D.new()
			sb.add_child(cs)
			bn.add_child(sb)
			eb.append({"node": bn, "erde": null, "baum": null, "body": sb, "cs": cs, "schild": l, "st": -2, "nass": false})
		beete.append({"node": n, "zaun": zaun, "zaun_l": zl, "zaun_body": null, "beete": eb})


func auffrischen() -> void:
	for i in beete.size():
		var name: String = main.haus.grund[i].name
		var d := daten(name)
		var f: Dictionary = beete[i]
		var z: Node3D = f.zaun
		var hat_zaun: bool = name != "" and bool(d.get("z", false))
		if hat_zaun != (z.get_node_or_null("Gatter") != null):
			for c in z.get_children():
				if c.name == "Gatter" or c is StaticBody3D:
					c.queue_free()
			if hat_zaun:
				var g := _mi(z, "ForstZaun", Vector3.ZERO)
				g.name = "Gatter"
				var zb := StaticBody3D.new()
				z.add_child(zb)
				for bx in [[Vector3(5.4, 1.0, 0.2), Vector3(0, 0.5, 4.0)], [Vector3(0.2, 1.0, 8.0), Vector3(-2.7, 0.5, 0)], [Vector3(0.2, 1.0, 8.0), Vector3(2.7, 0.5, 0)],
						[Vector3(2.0, 1.0, 0.2), Vector3(-1.7, 0.5, -4.0)], [Vector3(2.0, 1.0, 0.2), Vector3(1.7, 0.5, -4.0)]]:
					main.haus._box(zb, bx[0], bx[1])
		(f.zaun_l as Label3D).text = ("Forst von %s" % name) if hat_zaun else ""
		for b in BEETE.size():
			var e: Dictionary = f.beete[b]
			var bd: Array = d.b[b] if name != "" else [-1, 0.0, 0.0]
			var st := int(bd[0])
			var ist_nass: bool = float(bd[2]) > Time.get_unix_time_from_system()
			if e.erde == null or bool(e.nass) != ist_nass:
				if e.erde != null:
					(e.erde as Node3D).queue_free()
				e.erde = _mi(e.node, "ForstBeetNass" if ist_nass else "ForstBeet", Vector3.ZERO)
				e.nass = ist_nass
			(e.schild as Label3D).text = "leer" if st < 0 else ("Stumpf" if st == 5 else NAMEN[st] + ("\nnass" if ist_nass and st < 4 else ""))
			if int(e.st) == st and (e.baum != null or st < 0):
				continue
			var alt_st := int(e.st)
			e.st = st
			if e.baum != null and is_instance_valid(e.baum):
				(e.baum as Node3D).queue_free()
			e.baum = null
			if st >= 0:
				var m := _mi(e.node, "ForstStumpf" if st == 5 else MESH[st], Vector3(0, 0.1, 0))
				var sk: float = 1.0 if st == 5 else SKALA[st]
				m.scale = Vector3.ONE * sk
				m.rotation.y = DREH[b]
				e.baum = m
				if alt_st >= -1 and alt_st != st and not headless:  # gewachsen: ploppt auf
					m.scale = Vector3.ONE * sk * 0.6
					m.create_tween().tween_property(m, "scale", Vector3.ONE * sk, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var sb: StaticBody3D = e.body
			var hackbar := st >= 2 and st <= 4
			var cy: CylinderShape3D = (e.cs as CollisionShape3D).shape
			cy.radius = STAMM_R[st] if hackbar else 0.1
			cy.height = STAMM_H[st] if hackbar else 0.2
			(e.cs as CollisionShape3D).position.y = cy.height * 0.5 + 0.1
			sb.position.y = 0.0 if hackbar else -50.0
			hp[i * 10 + b] = max_hp(st) if hackbar else 0.0


func _sig() -> String:
	var s := ""
	var jetzt := Time.get_unix_time_from_system()
	for i in beete.size():
		var name: String = main.haus.grund[i].name
		var d := daten(name)
		s += name + str(d.get("z", false))
		for bd in d.b:
			s += "%d%d," % [int(bd[0]), 1 if float(bd[2]) > jetzt else 0]
	return s


func _process(delta: float) -> void:
	if main == null or not main.in_game or beete.is_empty():
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.25
		wachs_acc += 0.25
		if multiplayer.is_server() and wachs_acc >= 1.0:
			wachs_acc -= 1.0
			wachsen(1.0)
			sync_acc -= 1.0
			if dirty and sync_acc <= 0.0:  # Fortschritt alle 30 s, neue Stufe sofort
				sync_acc = 30.0
				dirty = false
				main.sync_prog.rpc(main.prog)
		var s := _sig()
		if s != sig:
			sig = s
			auffrischen()
	if headless or main.haus.platziert == 0:
		return
	_schauen()


# ---------------------------------------------------------------- Hinschauen, Karte, [E], Axt

func info(id: int) -> Dictionary:
	var i := id / 10
	var b := id % 10
	if i >= beete.size() or b >= BEETE.size():
		return {}
	var name: String = main.haus.grund[i].name
	var st := int(beet(name, b)[0]) if name != "" else -1
	if st < 2 or st > 4:
		return {}
	var ich: String = str(main.local_player.player_name) if main.local_player else ""
	return {"name": "%s von %s" % [NAMEN[st], name], "pos": _welt(i, FORST + BEETE[b]), "r": STAMM_R[st], "h": STAMM_H[st],
		"hp": float(hp.get(id, max_hp(st))), "max": max_hp(st), "alive": true, "locked": ich != name,
		"msg": "Das ist der Forst von %s. Fällen darf nur %s." % [name, name], "color": Color(0.5, 0.35, 0.2)}


func _schaut(wo: Vector3, reich: float, genau := 0.86) -> float:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return -1.0
	if main._flat(lp.global_position).distance_to(main._flat(wo)) > reich:
		return -1.0
	var d: float = main.interact.blick(wo, self)
	return d if d > genau else -1.0


func _schauen() -> void:
	ziel = []
	var lp = main.local_player
	if lp == null:
		return
	for i in beete.size():
		if main.haus.grund[i].name == "" or main._flat(lp.global_position).distance_to(main._flat(_welt(i, FORST))) > 9.0:
			continue
		var best := -1.0
		for b in BEETE.size():
			var d := _schaut(_welt(i, FORST + BEETE[b] + Vector3(0, 0.4, 0)), 3.6)
			if d > best:
				best = d
				ziel = ["beet", i, b]
		var df := _schaut(_welt(i, FASS + Vector3(0, 0.7, 0)), 3.0, 0.9)
		if df > best:
			best = df
			ziel = ["fass", i, 0]
		var dz := _schaut(_welt(i, FORST + Vector3(0, 0.8, -4.0)), 4.0, 0.9)
		if dz > best and not bool(daten(main.haus.grund[i].name).get("z", false)):
			ziel = ["zaun", i, 0]
		if not ziel.is_empty():
			_karte()
			return


func _karte() -> void:
	var st = main.stationen
	var i: int = ziel[1]
	var name: String = main.haus.grund[i].name
	var mein: bool = name == str(main.local_player.player_name)
	var s := ""
	var wo: Vector3
	match ziel[0]:
		"fass":
			s = "[b]Wasserfass[/b]\nGießkanne: [b]%d / %d[/b] Güsse\n[color=#2f7a1f][b][E] Kanne füllen[/b][/color]" % [meine_kanne, KANNE_GUESSE]
			wo = _welt(i, FASS + Vector3(0, 1.6, 0))
		"zaun":
			s = "[b]Zaun für den Forst[/b]\nMit Zaun wachsen die Bäume 50 %% schneller.\nKostet %d Holz vom Holzstapel (da sind %d)." % [ZAUN_HOLZ, int(main.haus.holz(name))]
			if mein:
				s += "\n[color=#2f7a1f][b][E] Zaun bauen[/b][/color]"
			wo = _welt(i, FORST + Vector3(0, 1.8, -4.0))
		_:
			var b: int = ziel[2]
			var bd := beet(name, b)
			var stu := int(bd[0])
			var nass_jetzt := nass(name, b)
			s = "[b]Forst von %s[/b]  ·  Beet %d\n" % [name, b + 1]
			if stu < 0 or stu == 5:
				s += ("Hier steht noch ein Stumpf. " if stu == 5 else "Leeres Beet. ") + "Ein Setzling kostet %s." % main.fmt(preis())
				if mein:
					s += "\n[color=#2f7a1f][b][E] Setzling pflanzen[/b][/color]"
			elif stu == 4:
				s += "[b]Prachtbaum![/b] Ganz alt, gibt das beste Holz.\n[color=#2f7a1f]Mit der Axt fällen, im Takt hauen![/color]"
			else:
				var pz := int(100.0 * float(bd[1]) / ZEIT[stu])
				s += "[b]%s[/b]: %d %% bis %s\n" % [NAMEN[stu], pz, NAMEN[stu + 1]]
				s += ("Die Erde ist nass: er wächst%s." % (" (Zaun: +50 %%)" if bool(daten(name).get("z", false)) else "")) if nass_jetzt else "Die Erde ist trocken: er wächst nicht!"
				if not nass_jetzt:
					s += "\n[color=#2f7a1f][b][E] Gießen[/b][/color] (Kanne: %d)" % meine_kanne if meine_kanne > 0 else "\n[color=#6b4a1e]Erst die Gießkanne am Wasserfass füllen.[/color]"
				if stu >= 2:
					s += "\n[color=#6b4a1e]Fällen geht schon, aber älter gibt es mehr und schöneres Holz.[/color]"
			wo = _welt(i, FORST + BEETE[b] + Vector3(0, 2.2, 0))
	st.fremd = [wo, main.icon_tex("st_gbaum"), s]


func target(_pos: Vector3) -> Array:
	if ziel.is_empty() or main.local_player == null or main.overlay_kind != "":
		return []
	var i: int = ziel[1]
	var name: String = main.haus.grund[i].name
	var mein: bool = name == str(main.local_player.player_name)
	match ziel[0]:
		"fass":
			return ["forst", "fass", i, 0]
		"zaun":
			return ["forst", "zaun", i, 0] if mein else []
		_:
			var b: int = ziel[2]
			var stu := int(beet(name, b)[0])
			if (stu < 0 or stu == 5) and mein:
				return ["forst", "pflanzen", i, b]
			if stu >= 0 and stu <= 3 and not nass(name, b) and meine_kanne > 0:
				return ["forst", "giessen", i, b]
	return []


func prompt(t: Array) -> String:
	match t[1]:
		"fass":
			return "[E] Gießkanne füllen"
		"zaun":
			return "[E] Zaun bauen (%d Holz)" % ZAUN_HOLZ
		"pflanzen":
			return "[E] Setzling pflanzen (%s)" % main.fmt(preis())
	return "[E] Gießen (Kanne: %d)" % meine_kanne


func use(t: Array) -> void:
	req_aktion.rpc_id(1, t[1], t[2], t[3])


# ---------------------------------------------------------------- Selbsttest, Kontrollbilder, Prüfung

func selbsttest() -> Array:
	var f := []
	var alt_f = main.prog.get("forst")
	var alt_h = main.prog.get("haus")
	var geld: float = main.money
	var nm: String = main._pname(1)
	main.prog["forst"] = {}
	main.prog["haus"] = {nm: {"st": 0, "holz": 0.0, "m": {}}}
	print("MP forst.gd:610 ", main.money)
	main.money = preis() * 2.0
	if pflanzen(nm, 0) != "" or int(beet(nm, 0)[0]) != 0 or pflanzen(nm, 0) == "":
		f.append("forst pflanzen %s" % str(beet(nm, 0)))
	kannen[1] = 0
	if giessen(1, nm, 0) == "":
		f.append("forst giessen ohne wasser")
	wachsen(ZEIT[0] + 1.0)
	if int(beet(nm, 0)[0]) != 0:
		f.append("forst wächst trocken")
	kannen[1] = 2
	if giessen(1, nm, 0) != "" or int(kannen[1]) != 1 or not nass(nm, 0):
		f.append("forst giessen")
	wachsen(ZEIT[0] + 1.0)
	if int(beet(nm, 0)[0]) != 1:
		f.append("forst wachsen %s" % str(beet(nm, 0)))
	main.prog.forst[nm].z = true
	wachsen(ZEIT[1] / ZAUN_MULT + 1.0)
	if int(beet(nm, 0)[0]) != 2:
		f.append("forst zaun %s" % str(beet(nm, 0)))
	main.prog.forst[nm].b[0] = [4, 0.0, 0.0]
	var drops0: int = main.drops.size()
	var qs := faellen(1, nm, 0, main.CENTER + Vector3(10, 0, 10))
	if qs.size() != 6 or int(beet(nm, 0)[0]) != 5 or main.drops.size() <= drops0:
		f.append("forst fällen %s %s" % [str(qs), str(beet(nm, 0))])
	if alt_f == null:
		main.prog.erase("forst")
	else:
		main.prog["forst"] = alt_f
	if alt_h == null:
		main.prog.erase("haus")
	else:
		main.prog["haus"] = alt_h
	print("MP forst.gd:642 ", main.money)
	main.money = geld
	kannen.erase(1)
	return f


func posen() -> void:
	var ma = main
	var nm := str(ma.local_player.player_name)
	ma.shot_posen.append(["forst", func():
		var jetzt := Time.get_unix_time_from_system()
		ma.prog["forst"] = {nm: {"z": true, "b": [[0, 10.0, jetzt + 200.0], [1, 0.0, 0.0], [2, 0.0, jetzt + 200.0], [3, 0.0, 0.0], [4, 0.0, 0.0], [5, 0.0, 0.0]]}}
		meine_kanne = 3
		await get_tree().create_timer(1.0).timeout
		var g: Node3D = ma.haus.grund[0].node
		ma._pose(g.global_transform * (FORST + Vector3(-1.0, 0.5, -8.5)), g.global_transform * (FORST + Vector3(0, 1.8, 0)), -0.1)])
	ma.shot_posen.append(["forst_giessen", func():
		aktion_fx(0, 2, "giessen")
		var g: Node3D = ma.haus.grund[0].node
		ma._pose(g.global_transform * (FORST + BEETE[2] + Vector3(-0.5, 0.2, -2.6)), g.global_transform * (FORST + BEETE[2] + Vector3(0, 0.6, 0)), -0.2)
		await get_tree().create_timer(0.6).timeout])
	ma.shot_posen.append(["stamm_guete", func():
		var lp = ma.local_player
		var fw: Vector3 = ma._flat(-lp.blick().basis.z).normalized()
		for q in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = ma.log_mesh
			mi.material_override = ma.guete.mat(3, q)
			ma.add_child(mi)
			mi.global_position = lp.global_position + fw * 2.6 + fw.cross(Vector3.UP) * ((q - 1.5) * 0.7) + Vector3(0, 0.3, 0)
			mi.rotation = Vector3(PI / 2, atan2(fw.x, fw.z), 0)])


## Beete, Bäume, Fass, Kanne, Schilder und Zaun dürfen nicht ineinander oder ins Haus stecken
func check_innen() -> void:
	var teile := []  # [name, AABB im Grundstück]
	var mb := func(mesh: String, pos: Vector3, sk := 1.0, ry := 0.0) -> AABB:
		var m: Mesh = main.glb_mesh(GLB, mesh)
		return Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * sk), pos) * m.get_aabb()
	var hb: AABB = main.haus.haus_mesh("HausBlock", 0).get_aabb()  # Update 149: vier Formen, zusammen die größte Hülle
	for k in range(1, 4):
		hb = hb.merge(main.haus.haus_mesh("HausBlock", k).get_aabb())
	teile.append(["haus", AABB(main.haus.HAUS_POS + hb.position, hb.size)])
	teile.append(["stapel", mb.call("HausStapel", main.haus.STAPEL_POS, 1.0, PI / 2)])
	teile.append(["schild", AABB(main.haus.SCHILD_POS + main.haus.haus_mesh("HausSchild", 0).get_aabb().position, main.haus.haus_mesh("HausSchild", 0).get_aabb().size)])
	teile.append(["fass", mb.call("ForstFass", FASS)])
	teile.append(["kanne", mb.call("ForstKanne", KANNE)])
	for b in BEETE.size():
		teile.append(["beet%d" % b, mb.call("ForstBeet", FORST + BEETE[b])])
		teile.append(["pflock%d" % b, mb.call("ForstPflock", FORST + BEETE[b] + PFLOCK)])
		var kr: AABB = mb.call("ForstPracht", FORST + BEETE[b] + Vector3(0, 0.1, 0), SKALA[4], DREH[b])
		teile.append(["krone%d" % b, AABB(kr.position + Vector3(0, 2.5, 0), kr.size - Vector3(0, 2.5, 0))])  # nur die Krone (der Stamm steht im Beet)
	for a in teile.size():
		for c in range(a + 1, teile.size()):
			if (teile[a][1] as AABB).intersects(teile[c][1]):
				print("U121CHECK forst %s und %s überlappen" % [teile[a][0], teile[c][0]])
	var za: AABB = mb.call("ForstZaun", FORST)
	for t in teile:
		var bx: AABB = t[1]
		if str(t[0]).begins_with("krone"):
			continue  # Kronen hängen über den Zaun, das ist in Ordnung
		if str(t[0]).begins_with("beet") or str(t[0]).begins_with("pflock"):
			if not za.encloses(AABB(bx.position, Vector3(bx.size.x, 0.1, bx.size.z))):
				print("U121CHECK forst %s steht nicht im Zaun %s %s" % [t[0], str(bx), str(za)])
		elif bx.intersects(za.grow(-0.05)):
			print("U121CHECK forst Zaun schneidet %s" % t[0])
	if not main.haus.PLATZ.encloses(AABB(Vector3(za.position.x, 0.5, za.position.z), Vector3(za.size.x, 1.0, za.size.z))):
		print("U121CHECK forst Zaun ragt aus dem Grundstück")
