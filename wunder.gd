extends "res://ort7.gd"
## Update 145 Wunder: in den Zonen 14 bis 25 schläft je ein Wunder in der Landmarke der Zone (zonen.gd, Gruppe "landmarke").
## Jeder gefällte Baum dieser Zone (Hacken, Domino, Helfer-Werkzeug) lockt Glühwürmchen an. Sind genug da, weckt [E] das Wunder:
## Lichtsäule, eine Axt für jeden, und im Wunder-Garten im Camp wird die Stein-Figur bunt. Jedes Wunder kann für immer etwas Eigenes.
## Sind alle zwölf wach, wächst am Laternenbaum jeden Tag eine Goldene Frucht für jeden.
## Daten: main.prog.wunder {"n": {"14": Bäume}, "w": {"14": 1}}

const VON := 14
const BIS := 25
const WECK_WEG := 11.0
const GLB_W := "res://models/wunder.glb"  # art/wunder.py
## Zone -> [Name, was es kann, Farbe, Schild, Modell (leer = Blickfang der Zone)]
const WUNDER := {
	14: ["Wirbel-Laub", "Das Laub trägt euch: 6 % schneller laufen", Color(1.0, 0.6, 0.2), "Laub", ""],
	15: ["Ufer-Frosch", "Frösche helfen tragen: 4 Stämme mehr im Rucksack", Color(0.5, 1.0, 0.45), "Frosch", "UferFrosch"],
	16: ["Glut-Säulen", "Warme Rinde: Harz tropft doppelt so oft", Color(1.0, 0.45, 0.15), "Glut", ""],
	17: ["Frischer Trieb", "Neues Leben: jeder zwölfte Baum gibt einen Stamm mehr", Color(0.65, 1.0, 0.35), "Trieb", ""],
	18: ["Riesen-Geode", "Klarer Blick: Schläge genau im Takt treffen härter", Color(0.45, 0.85, 1.0), "Geode", ""],
	19: ["Sprung-Pilz", "Federnde Füße: 15 % höher springen", Color(0.65, 0.5, 1.0), "Pilz", "Riesenpilz"],
	20: ["Moos-Riese", "Langer Atem: die Combo wächst 20 Schläge weiter", Color(0.7, 0.95, 0.7), "Moos", "Moosstamm"],
	21: ["Mondtor", "Blütenwind: Domino ist eine Stufe stärker", Color(1.0, 0.65, 0.8), "Mondtor", ""],
	22: ["Goldene Axt", "Goldene Hände: 8 % mehr Geld beim Verkaufen", Color(1.0, 0.82, 0.25), "Gold-Axt", ""],
	23: ["Gefallener Stern", "Sternenlicht: nachts 10 % mehr Schaden", Color(0.75, 0.85, 1.0), "Stern", ""],
	24: ["Singender Kristall", "Reiner Klang: kritische Treffer sind stärker", Color(0.85, 0.95, 1.0), "Kristall", "KristallGruppe"],
	25: ["Runen-Tor", "Altes Wissen: ihr findet öfter neue Äxte", Color(0.75, 0.4, 1.0), "Runen", ""],
}

var figuren := {}            # Zone -> MeshInstance3D auf dem Sockel
var lampen := {}             # Zone -> Laterne am Baum
var stein: StandardMaterial3D
var sig := "-"
var acc := 0.0
var land_acc := 0.0
var ziel_land: Node3D        # Landmarke im Blick (lokal)


func _init() -> void:
	ab = VON
	titel = "Wunder-Garten"
	neu_text = "Zwölf Wunder schlafen in den fernen Zonen. Weckt sie!"
	icon = "wu_22"
	PLATZ = AABB(Vector3(-4.0, 0.1, -3.4), Vector3(8.0, 5.0, 6.9))


# ---------------------------------------------------------------- Regeln

## So viele Bäume der Zone braucht das Wunder (etwa ein Drittel der Zeit, die man dort bleibt, die letzten drei Zonen sind kurz)
static func noetig(z: int) -> int:
	return 300 if z < 23 else 150


func baeume(z: int) -> int:
	return int(main.prog.get("wunder", {}).get("n", {}).get(str(z), 0))


func wach(z: int) -> bool:
	return main.prog.get("wunder", {}).get("w", {}).has(str(z))


func anzahl() -> int:
	return main.prog.get("wunder", {}).get("w", {}).size()


## Ziel-Karte: ein Wunder ist so weit und wartet nur noch aufs Wecken
func bereit() -> int:
	for z in WUNDER:
		if z <= int(main.unlocked_zone) and not wach(z) and baeume(z) >= noetig(z):
			return z
	return 0


func alle() -> bool:
	return anzahl() == WUNDER.size()


## Host: ein Baum der Zone z ist gefällt
func baum(z: int) -> void:
	main.draussen.spaet.baum(z)  # Update 165: große Ereignisse der letzten Zonen
	if not WUNDER.has(z) or wach(z):
		return
	var d := daten("wunder")
	var n: Dictionary = d.get("n", {})
	var alt := int(n.get(str(z), 0))
	if alt >= noetig(z):
		return
	n[str(z)] = alt + 1
	d["n"] = n
	if alt + 1 == noetig(z):
		main.sync_prog.rpc(main.prog)
		bereit_fx.rpc(z)


## Host: wecken. false = noch nicht so weit
func wecken(z: int) -> bool:
	if not WUNDER.has(z) or wach(z) or baeume(z) < noetig(z):
		return false
	var d := daten("wunder")
	var w: Dictionary = d.get("w", {})
	w[str(z)] = 1
	d["w"] = w
	return true


@rpc("any_peer", "call_local", "reliable")
func req_wecken(z: int, pos: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var p = main._player(main._sender())
	if p == null or not pos.is_finite() or main._flat(p.global_position).distance_to(main._flat(pos)) > WECK_WEG + 4.0 or not wecken(z):
		return
	main.sync_prog.rpc(main.prog)
	wecken_fx.rpc(z, pos)
	fk.erfahrung.geben(p.peer_id, "fund")
	await get_tree().create_timer(5.0).timeout  # erst das Wunder feiern, dann die Axt
	for pl in main.players_node.get_children():
		main.beute.geben(pl.peer_id, main.beute.wurf(z, 2), pos, "wunder")


@rpc("any_peer", "call_local", "reliable")
func req_frucht() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not da(s) or not alle() or not fk.heute_frei(s, "wunder", 1):
		return
	fk.heute_plus(s, "wunder")
	main._give(s, "gold", 1)
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Du pflückst eine Goldene Frucht vom Laternenbaum. Nach der Nacht im Camp wächst eine neue!")


# ---------------------------------------------------------------- In der Zone: Landmarke, Glühwürmchen, Wecken

func _landmarken(z := 0) -> Array:
	return get_tree().get_nodes_in_group("landmarke").filter(func(o): return not o.is_queued_for_deletion() and (z == 0 or int(o.get_meta("zone")) == z))


func _naechste(z: int) -> Node3D:
	var lp = main.local_player
	var best: Node3D = null
	for o in _landmarken(z):
		if lp and (best == null or o.global_position.distance_squared_to(lp.global_position) < best.global_position.distance_squared_to(lp.global_position)):
			best = o
	return best


@rpc("authority", "call_local", "reliable")
func bereit_fx(z: int) -> void:
	if headless:
		return
	var o := _naechste(z)
	var wo := "Such den besonderen Ort in Zone %d" % z
	if o:
		fk.wegvogel.zeig(o.global_position)
		wo = tr("Folge den Pfeilen am Boden")
	main.show_banner("DAS WUNDER ERWACHT GLEICH!", "%s: %s. Weck es mit [E]!" % [WUNDER[z][0], wo])
	main.play_sfx("klingel", null, 0.0, 0.8)


@rpc("authority", "call_local", "reliable")
func wecken_fx(z: int, pos: Vector3) -> void:
	sig = "-"
	if headless:
		return
	var c: Color = WUNDER[z][2]
	main.show_banner("WUNDER GEWECKT: " + str(WUNDER[z][0]).to_upper(), "%s  ·  %d von %d wach" % [WUNDER[z][1], anzahl(), WUNDER.size()])
	main.play_fanfare()
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = pos
	var saeule := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 2.4
	cm.height = 40.0
	cm.radial_segments = 10
	cm.cap_top = false
	cm.cap_bottom = false
	saeule.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, 0.45)
	saeule.material_override = m
	saeule.position.y = 20.0
	n.add_child(saeule)
	var fig := _figur(z)         # das Wunder steigt aus der Landmarke auf und fliegt als Stern Richtung Camp
	fig.position.y = 2.0
	fig.scale *= 1.8
	n.add_child(fig)
	var heim: Vector3 = (main._flat(main.CENTER) - main._flat(pos)).normalized()
	var tw := n.create_tween()
	tw.tween_property(fig, "position", Vector3(0, 6.0, 0), 2.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(fig, "rotation:y", TAU * 3.0, 2.2)
	tw.tween_property(fig, "position", heim * 90.0 + Vector3(0, 55.0, 0), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(saeule, "scale", Vector3(0.05, 1, 0.05), 1.6)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 1.6)
	tw.tween_callback(n.queue_free)
	main.confetti_at(pos + Vector3(0, 3, 0))


## Glühwürmchen um die Landmarken in der Nähe: je weiter, desto mehr. Wach = ein ruhiger Kranz bleibt.
func _glimmer() -> void:
	for o in _landmarken():
		var z := int(o.get_meta("zone"))
		var teil_n := 24 if wach(z) else int(ceil(40.0 * baeume(z) / noetig(z)))
		if int(o.get_meta("glimmer", -1)) == teil_n:
			continue
		o.set_meta("glimmer", teil_n)
		var g: CPUParticles3D = o.get_node_or_null("Glimmer")
		if teil_n <= 0:
			continue
		if g == null:
			g = _wuermchen(WUNDER[z][2])
			o.add_child(g)
		g.amount = teil_n


func _wuermchen(c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Glimmer"
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 3.0
	p.emission_ring_inner_radius = 1.4
	p.emission_ring_height = 2.4
	p.position.y = 1.6
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_max = 0.15
	p.orbit_velocity_min = 0.0
	p.tangential_accel_min = 0.1
	p.tangential_accel_max = 0.2
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = c.lerp(Color(1, 1, 0.7), 0.35)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 70.0
	return p


# ---------------------------------------------------------------- Garten im Camp

## Sockel-Oberkante, gleiche Zahlen wie art/wunder.py SOCKEL
static func sockel(i: int) -> Vector3:
	var a := deg_to_rad(-105.0 + 30.0 * i if i < 8 else [-75.0, -25.0, 25.0, 75.0][i - 8])
	var r := 3.3 if i < 8 else 1.9
	return Vector3(r * sin(a), 0.95 if i < 8 else 0.55, r * cos(a) - 0.6)


## Kleine Figur eines Wunders, passend für den Sockel (bis 1,05 m breit, 1,15 m hoch), steht mit dem Fuß auf ihrem Ursprung
func _figur(z: int) -> MeshInstance3D:
	var eigen: String = WUNDER[z][4]
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(main.zonen.GLB, eigen) if eigen != "" else main.glb_mesh(main.zonen.BLICK_GLB, "Blick%d" % z)
	if eigen == "":
		mi.material_override = main.zonen.blick_stoff
	var g := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * minf(1.05 / maxf(g.size.x, g.size.z), 1.15 / g.size.y)
	return mi


func _ort() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB_W, "WunderGarten")
	mi.material_override = main.zonen.blick_stoff
	node.add_child(mi)
	fk.teil(node, "handel", "WunderTor", Vector3.ZERO)  # Update 149: Blütenbogen am Eingang (art/handel.py)
	stein = StandardMaterial3D.new()
	stein.albedo_color = Color(0.5, 0.5, 0.52)
	var boxen := [[Vector3(0.7, 3.0, 0.7), Vector3(0, 1.5, 2.95)]]
	for i in WUNDER.size():
		var z := VON + i
		var p := sockel(i)
		var f := _figur(z)
		var g := f.mesh.get_aabb()
		f.position = p - Vector3(0, g.position.y * f.scale.y, 0)
		node.add_child(f)
		figuren[z] = f
		schild(str(WUNDER[z][3]), p + Vector3(0, -0.31, -0.485), 20)
		boxen.append([Vector3(0.95, p.y + 0.8, 0.95), Vector3(p.x, (p.y + 0.8) * 0.5, p.z)])
		var l := MeshInstance3D.new()
		l.mesh = main.glb_mesh(GLB_W, "WunderLampe")
		l.material_override = main.zonen.blick_stoff
		var s := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		l.position = Vector3(s * (0.55 + 0.33 * k), 2.72 + 0.12 * (k % 3) + (0.25 if k < 3 else 0.0), 2.35 - 0.12 * (k % 2))
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.visibility_range_end = 70.0
		l.visible = false
		node.add_child(l)
		lampen[z] = l
	fk.kollision(node, boxen)
	laterne(Vector3(0, 2.5, 1.6), 8.0)
	sig = "-"


func _auffrischen() -> void:
	var s := str(main.prog.get("wunder", {}).get("w", {}).keys())
	if s == sig:
		return
	var neu := sig != "-"
	sig = s
	for z in WUNDER:
		var f: MeshInstance3D = figuren[z]
		var an_: bool = wach(z)
		if an_ and neu and not (lampen[z] as Node3D).visible:
			main.confetti_at(f.global_position + Vector3(0, 1, 0))
		f.material_override = stein if not an_ else (main.zonen.blick_stoff if WUNDER[z][4] == "" else null)
		(lampen[z] as Node3D).visible = an_


func _takt(delta: float) -> void:
	if headless:
		return
	land_acc -= delta
	if land_acc <= 0.0:
		land_acc = 1.0
		_glimmer()
		ziel_land = null
		for o in _landmarken():
			if fk.nah(o, WECK_WEG + 2.0):
				ziel_land = o
	if _land_ziel():
		var z := int(ziel_land.get_meta("zone"))
		var w: Array = WUNDER[z]
		var t_ := "[b]%s[/b]\n%s\n" % [w[0], w[1]]
		if wach(z):
			t_ += "[color=#2f7a1f][b]Ist wach![/b][/color]"
		elif baeume(z) >= noetig(z):
			t_ += "[color=#2f7a1f][b]Bereit zum Wecken![/b][/color]"
		else:
			t_ += "Bäume in dieser Zone: [b]%d / %d[/b]" % [baeume(z), noetig(z)]
		fk.karte(ziel_land.global_position + Vector3(0, 3.0, 0), "wu_%d" % z, t_)


func _nah(delta: float) -> void:
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_auffrischen()
	for z in figuren:
		if wach(z):
			(figuren[z] as Node3D).rotation.y += delta * 0.35
	var i := 0
	for z in lampen:
		(lampen[z] as Node3D).rotation.z = sin(t() * 1.3 + i) * 0.08
		i += 1
	if _ziel():
		fk.karte(welt(Vector3(0, 2.4, 0.6)), icon, "[b]Wunder-Garten[/b]\n%d von %d Wundern sind wach" % [anzahl(), WUNDER.size()])


func _land_ziel() -> bool:
	return is_instance_valid(ziel_land) and fk.schaut(ziel_land.global_position + Vector3(0, 1.6, 0), WECK_WEG, 0.85)


func _ziel() -> bool:
	return node != null and fk.schaut(welt(Vector3(0, 1.2, 0.9)), 7.5, 0.85)


func target(_pos: Vector3) -> Array:
	if _land_ziel():
		return ["land", int(ziel_land.get_meta("zone"))]
	return ["garten"] if _ziel() else []


func _frucht_da() -> bool:
	return alle() and fk.heute_frei(main._my_id(), "wunder", 1)


func prompt(z_: Array) -> String:
	if z_[0] == "garten":
		return "[E] Goldene Frucht pflücken" if _frucht_da() else "[E] Alle Wunder ansehen"
	var z := int(z_[1])
	if wach(z):
		return "%s ist wach" % WUNDER[z][0]
	return "[E] Wunder wecken" if baeume(z) >= noetig(z) else "Fäll hier noch %d Bäume, dann erwacht das Wunder" % (noetig(z) - baeume(z))


func use(z_: Array) -> void:
	if z_[0] == "garten":
		if _frucht_da():
			req_frucht.rpc_id(1)
		else:
			auf()
	elif is_instance_valid(ziel_land) and not wach(int(z_[1])) and baeume(int(z_[1])) >= noetig(int(z_[1])):
		req_wecken.rpc_id(1, int(z_[1]), ziel_land.global_position)


func fuellen() -> void:
	kopf("WUNDER-GARTEN  %d / %d" % [anzahl(), WUNDER.size()], icon, "Fäll Bäume in der Zone, dann weck das Wunder an seinem Ort.")
	var ra: GridContainer = main.guistil.raster(main.overlay_body)
	for z in WUNDER:
		var w: Array = WUNDER[z]
		var stand := "[color=#2f7a1f][b]Wach[/b][/color]"
		if not wach(z):
			stand = "Zone %d noch zu" % z if z > int(main.unlocked_zone) and baeume(z) == 0 else ("[b]Bereit! Weck es in Zone %d[/b]" % z if baeume(z) >= noetig(z) else "Zone %d: [b]%d / %d Bäume[/b]" % [z, baeume(z), noetig(z)])
		main.guistil.kachel(ra, "wu_%d" % z, w[2], w[0], "%s\n%s" % [w[1], stand], [], "card_max" if wach(z) else ("card" if z <= int(main.unlocked_zone) else "card_off"))
	main.guistil.kachel(main.overlay_body, "item_gold", main.guistil.GOLD, "Laternenbaum", "Sind alle zwölf wach, wächst hier jeden Tag eine Goldene Frucht für jeden.", [], "card_max" if alle() else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("wunder", null)
	main.prog["wunder"] = {"n": {"14": noetig(14) - 2}}
	var sack: int = main.bag_cap(1)
	baum(13)
	baum(14)
	if wecken(14) or baeume(14) != noetig(14) - 1 or wecken(13):
		f.append("wunder zu früh")
	baum(14)
	baum(14)
	if baeume(14) != noetig(14) or not wecken(14) or wecken(14) or not wach(14) or alle():
		f.append("wunder wecken")
	main.prog.wunder["w"]["15"] = 1
	if main.bag_cap(1) != sack + 4:
		f.append("wunder rucksack")
	for z in WUNDER:
		main.prog.wunder["w"][str(z)] = 1
		if _figur(z).mesh == null:
			f.append("wunder figur %d" % z)
	if not alle():
		f.append("wunder alle")
	if alt == null:
		main.prog.erase("wunder")
	else:
		main.prog["wunder"] = alt
	return f


func posen() -> void:
	var probe := func():
		main.day_time = 0.4
		main.prog["wunder"] = {"n": {"20": 200}, "w": {"14": 1, "15": 1, "16": 1, "17": 1, "18": 1, "19": 1, "22": 1, "23": 1}}
		sig = "-"
	if not fk.orte_alle:  # wie im Spiel: Zone 14 geht auf, der Garten wächst aus dem Boden
		main.shot_posen.append(["wunder_frei", func():
			main.unlocked_zone = VON
			await get_tree().create_timer(3.0).timeout
			main._pose(welt(Vector3(0, 1.2, -7.5)), welt(Vector3(0, 1.5, 0)), 0.0)])
	pose("wundergarten", Vector3(0, 1.2, -7.5), Vector3(0, 1.5, 0), 0.0, probe)
	pose("wundergarten_nah", Vector3(-1.6, 0.9, -4.2), Vector3(0.6, 1.0, 1.5), 0.0, probe)
	pose("wundergarten_nacht", Vector3(2.5, 0.8, -6.0), Vector3(0, 1.8, 1.0), 0.0, func():
		probe.call()
		main.day_time = 0.95)
	main.shot_posen.append(["wundergarten_fenster", func(): auf()])
	for z in [15, 18, 24, 25]:
		main.shot_posen.append(["wunder_z%d" % z, _bild_land.bind(z, z == 25)])


## Kontrollbild: vor der Landmarke, Karte und Hinweis sichtbar (fx: im Moment des Weckens)
func _bild_land(z: int, fx: bool) -> void:
	main.open_overlay("")
	var b: Array = main.zonen.bild_pose(z, "blick")
	if b.is_empty():
		print("WUNDERBILD keine Stelle ", z)
		return
	main.prog["wunder"] = {"n": {"15": 180, "18": noetig(18), "24": noetig(24), "25": noetig(25)}, "w": {"24": 1}}
	await main.zonen._bild(b)
	main.ui_root.visible = true
	land_acc = 0.0
	await get_tree().create_timer(2.5).timeout
	var zl := target(Vector3.ZERO)
	print("WUNDERBILD z%d ziel=%s hinweis=%s" % [z, str(zl), prompt(zl) if not zl.is_empty() else "-"])
	if fx and not zl.is_empty():
		use(zl)
		await get_tree().create_timer(1.2).timeout
		print("WUNDERBILD geweckt=%s aexte=%d" % [str(wach(z)), main.beute.aexte_von(main._pname(1)).size()])
