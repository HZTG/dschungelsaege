extends "res://einfallort.gd"
## Runde 215: Grundlage für sehr große Tiere, die gemächlich durch den Wald ziehen (emma.gd, wummbo.gd).
## Der Host sucht einmal am Camp-Tag eine Strecke, auf der sie nirgends anstoßen (waldpfad.gd), und schickt sie allen. Danach rechnet jeder gleich weiter,
## alle zwei Sekunden kommt der Stand vom Host. Wer oben steht, fährt mit. Gebaut wird nur in der Nähe.

const PFAD := preload("res://waldpfad.gd")
const SICHT := 135.0
const TGLB := "res://models/tiere215.glb"

var frei := 3.0               # so viel Platz braucht es nach jeder Seite
var tempo := 1.0
var rast := 12.0
var box := AABB()             # wer hier steht, fährt mit
var vorn := 3.0               # so weit vor der Mitte ist die Nase
var bis_zone := 6
var pfad := PackedVector3Array()
var lang := PackedFloat32Array()
var s := 0.0
var ri := 1.0
var pause := 6.0
var ry := 0.0
var steht := true
var schritt := 0.0
var drin: Node3D
var uhr := 1000.0
var tag_ := -1                # Host
var sucht := false
var sofort := false            # nur beim Prüfen: ganz in einem Bild rechnen
var send := 0.0
var ms := {}                  # Host: Spieler -> letzter Griff (ms)
var _blase: Label3D
var _blase_t := 0.0


func offen() -> bool:
	return alle or int(main.unlocked_zone) >= ab


func bauen() -> void:
	node = Node3D.new()
	node.name = str(name) + "Ort"
	main.add_child(node)
	node.visible = false


# ---------------------------------------------------------------- Kinder füllen das aus

func aufbau() -> void:
	pass


func bild(_delta: float) -> void:
	pass


func host_takt(_delta: float) -> void:
	pass


func neuer_tag() -> void:
	pass


# ---------------------------------------------------------------- Weg

func da() -> bool:
	return pfad.size() > 2 and offen()


func ende() -> float:
	return lang[lang.size() - 1] if lang.size() else 0.0


func bei_m(m: float) -> Vector3:
	for i in range(1, pfad.size()):
		if m <= lang[i]:
			return pfad[i - 1].lerp(pfad[i], clampf((m - lang[i - 1]) / (lang[i] - lang[i - 1]), 0.0, 1.0))
	return pfad[pfad.size() - 1]


func hier_x() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, ry), bei_m(s))


## Host: heute ein anderer Waldweg als gestern, aber nur, wenn niemand zusieht
func _suchen() -> void:
	sucht = true
	var tag := int(main.draussen.klima.tage())
	var r0: float = main.ZR[maxi(ab - 1, 1)] + 3.0
	var r1: float = main.ZR[clampi(int(main.unlocked_zone), ab, bis_zone)] - 4.0
	var w := PFAD.new()
	w.main = main
	w.fk = fk
	w.sofort = sofort
	var meiden := []
	for z in range(ab, clampi(int(main.unlocked_zone), ab, bis_zone) + 1):
		meiden += w.meiden(z)
		if not sofort:  # jede Zone rechnet lange: eine je Bild, sonst hakt es an jedem neuen Morgen
			await get_tree().process_frame
			if not is_inside_tree():
				return
	var best := PackedVector3Array()
	for i in main.TRAILS:
		var p: PackedVector3Array = await w.strecke(posmod(tag + i, main.TRAILS), r0, r1, frei, 12, meiden)
		if not is_inside_tree():
			return
		if p.size() > best.size():
			best = p
		if best.size() * PFAD.SCHRITT >= 40.0:
			break
	sucht = false
	tag_ = tag
	if best.size() < 7:
		return
	neuer_tag()
	pfad_fx.rpc(best)
	_senden()


@rpc("authority", "call_local", "reliable")
func pfad_fx(p: PackedVector3Array) -> void:
	pfad = p
	lang = PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		lang.append(lang[i - 1] + p[i].distance_to(p[i - 1]))
	s = 0.0
	ri = 1.0
	pause = 4.0
	var v := bei_m(2.0) - bei_m(0.0)
	ry = atan2(-v.x, -v.z)


func _senden(id := 0) -> void:
	if id:
		stand.rpc_id(id, s, ri, pause)
	else:
		stand.rpc(s, ri, pause)


@rpc("authority", "call_remote", "unreliable")
func stand(s_: float, ri_: float, pause_: float) -> void:
	if absf(s - s_) > 0.8:
		s = s_
	ri = ri_
	pause = pause_


func fuer_neue(id: int) -> void:
	if pfad.size() > 2:
		pfad_fx.rpc_id(id, pfad)
		_senden(id)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main.local_player == null or node == null:
		return
	uhr += delta
	if multiplayer.multiplayer_peer != null and multiplayer.is_server() and offen() and not sucht:
		var weit_weg: bool = pfad.is_empty() or main.players_node.get_children().all(func(p): return p.global_position.distance_to(bei_m(s)) > 90.0)
		if tag_ != int(main.draussen.klima.tage()) and weit_weg:
			_suchen()
		if da():
			host_takt(delta)
			send -= delta
			if send <= 0.0:
				send = 2.0
				_senden()
	if not da():
		return
	var ab_: float = main._flat(main.local_player.global_position).distance_to(bei_m(s))
	if drin == null and ab_ < SICHT and not headless:
		_auf()
	elif drin and ab_ > SICHT + 25.0:
		_abbau()
	if drin:
		if _blase_t > 0.0:
			_blase_t -= delta
			if _blase_t <= 0.0:
				_blase.visible = false
		bild(delta)


func _auf() -> void:
	drin = Node3D.new()
	node.add_child(drin)
	node.visible = true
	node.global_transform = hier_x()
	aufbau()


func _abbau() -> void:
	if drin == null:
		return
	drin.queue_free()
	drin = null
	_blase = null
	node.visible = false


func _physics_process(delta: float) -> void:
	if not da() or main.local_player == null:
		return
	_lauf(delta)
	if drin == null:
		return
	var alt := node.global_transform
	var neu := hier_x()
	neu.origin.y = hoehe()
	node.global_transform = neu
	var lp = main.local_player
	if lp.ride_t < 0.0 and alt.origin.distance_to(neu.origin) < 3.0:
		var l: Vector3 = alt.affine_inverse() * lp.global_position
		if box.has_point(l):
			lp.global_position = neu * l
			lp.yaw += wrapf(neu.basis.get_euler().y - alt.basis.get_euler().y, -PI, PI)


## Der Wummbo wippt und legt sich hin
func hoehe() -> float:
	return absf(sin(schritt)) * 0.05


func _lauf(delta: float) -> void:
	var soll := bei_m(clampf(s + ri * 3.0, 0.0, ende())) - bei_m(clampf(s - ri * 2.0, 0.0, ende()))
	if pause > 0.0:
		pause -= delta
		steht = true
		if pause <= 0.0:
			ri = 1.0 if s <= ende() * 0.5 else -1.0
		if pause > 4.0:
			return
		soll = (bei_m(clampf(s + 4.0, 0.0, ende())) - bei_m(s)) if s <= ende() * 0.5 else (bei_m(clampf(s - 4.0, 0.0, ende())) - bei_m(s))
	var w := atan2(-soll.x, -soll.z)
	ry = rotate_toward(ry, w, delta * 0.75)
	if pause > 0.0:
		return
	steht = absf(wrapf(w - ry, -PI, PI)) > 0.6 or _jemand_davor()
	if steht:
		return
	s = clampf(s + ri * tempo * delta, 0.0, ende())
	schritt += delta * tempo * 1.5
	if (s >= ende() and ri > 0.0) or (s <= 0.0 and ri < 0.0):
		pause = rast


## Höflich: steht jemand direkt vor der Nase, wartet es
func _jemand_davor() -> bool:
	var x := hier_x().affine_inverse()
	for p in main.players_node.get_children():
		var l: Vector3 = x * p.global_position
		if l.y < 2.2 and l.z < -vorn + 0.6 and l.z > -vorn - 2.2 and absf(l.x) < 1.6:
			return true
	return false


func ist_oben(p: Vector3) -> bool:
	return box.has_point(hier_x().affine_inverse() * (p - Vector3(0, hoehe(), 0)))


func hoch(ort: Vector3) -> void:
	var lp = main.local_player
	lp.global_position = node.global_transform * ort
	lp.velocity = Vector3.ZERO
	main.play_sfx("klack", node.global_position, 0.0, 0.8)


# ---------------------------------------------------------------- Netz

## Host: darf der das gerade? (nah genug, nicht zu schnell hintereinander)
func darf(id: int, weit: float) -> bool:
	if not multiplayer.is_server() or not da() or main._player(id) == null or main._player(id).global_position.distance_to(bei_m(s)) > weit:
		return false
	if Time.get_ticks_msec() - int(ms.get(id, -9999)) < 250:
		return false
	ms[id] = Time.get_ticks_msec()
	return true


# ---------------------------------------------------------------- Helfer

func gt(mesh: String, pos := Vector3.ZERO, eltern: Node3D = null, datei := TGLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(datei, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.visibility_range_end = 220.0
	if mi.mesh.get_aabb().size.length() < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
	(eltern if eltern else drin).add_child(mi)
	return mi


func gelenk(pos: Vector3, eltern: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(eltern if eltern else drin).add_child(n)
	return n


func sagen(text: String, h: Vector3, sek := 4.0) -> void:
	if drin == null:
		return
	if _blase == null:
		_blase = fk.blase(drin, 0.0)
		_blase.visibility_range_end = 40.0
	_blase.text = text
	_blase.position = h
	_blase.visible = true
	_blase_t = sek


## Prüfen: eine kurze gerade Strecke, damit der Ablauf ohne den echten Wald läuft
func probe_weg() -> Dictionary:
	var alt := {"pfad": pfad, "lang": lang, "s": s, "ri": ri, "pause": pause, "ry": ry, "zone": main.unlocked_zone}
	main.unlocked_zone = main.MAX_ZONE
	var p := PackedVector3Array()
	for i in 20:
		p.append(main.CENTER + Vector3(130.0 + i * 2.5, 0, 0))
	pfad = p
	lang = PackedFloat32Array(range(20).map(func(i): return i * 2.5))
	s = 0.0
	ri = 1.0
	pause = 0.0
	if drin == null:
		_auf()
	return alt


func probe_ende(alt: Dictionary) -> void:
	_abbau()
	main.unlocked_zone = alt.zone
	alt.erase("zone")
	for k in alt:
		set(k, alt[k])


## Der echte Weg: lang genug und nirgends zu eng?
func probe_pfad() -> Array:
	var f := []
	var alt: int = main.unlocked_zone
	var w := PFAD.new()
	w.main = main
	w.fk = fk
	sofort = true
	var je := []
	for z in range(ab, bis_zone + 1):   # bis hierhin freigeschaltet: so lang ist der Weg
		main.unlocked_zone = z
		pfad = PackedVector3Array()
		lang = PackedFloat32Array()
		call("_suchen")
		je.append(int(ende()))
	print("GROSSTIER %s je freie Zone ab %d: %s" % [name, ab, je])
	sofort = false
	main.unlocked_zone = alt
	if ende() < 25.0:
		f.append("%s: Weg nur %.0f m" % [name, ende()])
	var eng := 99.0
	for m in int(ende()):
		eng = minf(eng, w.luft(bei_m(m), frei + 2.0))
	print("GROSSTIER %s: %.0f m Weg, Zone %d bis %d, engste Stelle %.1f m (halbe Breite %.1f)" % [name, ende(), main.zone_at(bei_m(0)), main.zone_at(bei_m(ende())), eng, frei])
	if eng < frei - 0.6:
		f.append("%s: Weg zu eng, %.1f m" % [name, eng])
	return f


func foto_da(nm: String, von: Vector3, nach: Vector3, zeit: float, vorher := Callable(), neig := 0.0) -> void:
	main.shot_posen.append([nm, func():
		main.unlocked_zone = maxi(main.unlocked_zone, 9)
		main.day_time = zeit
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		while sucht:
			await get_tree().process_frame
		sofort = true
		call("_suchen")
		sofort = false
		if not da():
			return
		s = ende() * 0.45
		pause = 0.0
		var v := bei_m(s + 2.0) - bei_m(s)
		ry = atan2(-v.x, -v.z)
		main._pose(hier_x() * von, hier_x() * nach, neig)
		main.zonen.sofort(bei_m(s))
		await get_tree().create_timer(1.5).timeout
		if vorher.is_valid():
			await vorher.call()
		main._pose(hier_x() * von, hier_x() * nach, neig)
		await get_tree().process_frame])
