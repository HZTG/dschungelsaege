extends Node
## Update 166: das Schiffswrack östlich der Winterinsel. Wer ins Wasser springt, taucht: Schauen und Vorwärts schwimmt, Leertaste steigt
## auf. Die Luft reicht nur kurz und lässt sich mit Scheiten von der Insel verbessern. Geht sie aus, bläst sich ein roter Ballon auf und
## trägt dich sanft nach oben aufs Floß: niemand stirbt. Fundstücke nimmt man im Vorbeischwimmen mit, sie stehen dann in Fietes Regal.
## Bewegen rechnet jeder für sich (player._local_move ruft schwimmt), Funde und Pumpe entscheidet der Host.

const FLOSS := Vector3(49.3, -0.35, -4.0)
const WRACK := Vector3(62.0, -8.0, -6.0)
const WEIT := 24.0                       # so weit vom Wrack darf man
const LUFT := [18.0, 26.0, 36.0, 50.0]
const LUFT_KOST := [6, 10, 14]
const FUNDE := ["Goldkiste", "Steuerrad", "Flaschenpost", "Axtkopf", "Blauer Edelstein", "Kompass", "Kapitänstasse", "Opas Taschenuhr"]
const ORTE := [Vector3(-5.0, 0.0, 7.5), Vector3(4.6, 0.1, 6.0), Vector3(-7.5, 0.1, -5.0), Vector3(7.5, 0.0, -2.0), Vector3(-1.0, 3.0, -1.0), Vector3(1.0, 2.9, 2.4), Vector3(-4.6, 0.1, 0.4), Vector3(0.6, 4.3, 5.4)]

var main: Node
var insel: Node
var headless := DisplayServer.get_name() == "headless"
var taucht := false
var luft := 18.0
var steigt := false                      # Ballon trägt nach oben
var node: Node3D
var stuecke: Array = []
var fische: Array = []
var tang: Array = []
var ballon: Node3D
var blasen: CPUParticles3D
var ebene: CanvasLayer
var balken: ProgressBar
var gefragt := {}                        # Fund -> ms, damit nicht jedes Bild gefragt wird
var uhr := 0.0
var glucker := 0.0


func floss() -> Vector3:
	return insel.ort.M + FLOSS


func ort() -> Vector3:
	return insel.ort.M + WRACK


func luft_max() -> float:
	return LUFT[clampi(int(insel.st("luft")), 0, LUFT.size() - 1)]


func errichten(eltern: Node3D) -> void:
	node = Node3D.new()
	eltern.add_child(node)
	node.position = WRACK
	taucht = false
	stuecke = []
	fische = []
	tang = []
	var t: Callable = insel.teil
	var fl: Node3D = t.call("TauchFloss", eltern, FLOSS, -PI / 2.0)   # die Fahne zeigt zur Insel
	insel.kiste(Vector3(3.9, 0.55, 3.9), FLOSS + Vector3(0, 0.02, 0), eltern)
	var l: Label3D = insel.d.schild("TAUCHEN", fl, Vector3(-0.98, 2.3, 1.545), 40, Color(1, 0.97, 0.9))
	l.visibility_range_end = 60.0
	# Meeresboden zum Anschauen (der feste liegt in main._build_inseln)
	var bo := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 34.0
	pm.bottom_radius = 34.0
	pm.height = 0.1
	pm.radial_segments = 24
	bo.mesh = pm
	bo.material_override = main._mat(Color(0.66, 0.62, 0.45))
	bo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(bo)
	var wr: MeshInstance3D = t.call("Wrack", node)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = wr.mesh.create_trimesh_shape()
	sb.add_child(cs)
	wr.add_child(sb)
	for k in 26:
		var a := k * 2.4
		var r := 6.0 + fposmod(k * 3.7, 15.0)
		var n: MeshInstance3D = t.call(["Seetang", "Koralle1", "Seetang", "Koralle2"][k % 4], node, Vector3(cos(a) * r, 0, sin(a) * r), a, 0.8 + 0.12 * (k % 5), false)
		n.visibility_range_end = 60.0
		if k % 2 == 0:
			tang.append(n)
	for i in FUNDE.size():
		var s := Node3D.new()
		node.add_child(s)
		s.position = ORTE[i]
		t.call("Fund%d" % i, s, Vector3.ZERO, i * 0.8, 1.15, false)
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.85, 0.5)
		li.omni_range = 4.0
		li.light_energy = 1.6
		li.position.y = 0.9
		li.distance_fade_enabled = true
		li.distance_fade_begin = 26.0
		s.add_child(li)
		stuecke.append(s)
	for k in 14:
		fische.append(t.call("Fisch", node, Vector3.ZERO, 0.0, 1.0 + 0.3 * (k % 3), false))
	ballon = t.call("Ballon", main.local_player, Vector3(0, 1.9, 0), 0.0, 1.0, false) if main.local_player and main.local_player.get_node_or_null("Ballon") == null else main.local_player.get_node("Ballon")
	ballon.name = "Ballon"
	ballon.visible = false
	blasen = insel.d.spaet.dinge.values()[0].staub(Vector3.ZERO, Color(0.8, 0.95, 1.0, 0.8), 14, 1.6, Vector3(0, 1.8, 0), 0.25, 0.03, -0.6, node)
	blasen.emitting = false


# ================================================================ Anzeige

func _anzeige(an: bool) -> void:
	if headless:
		return
	if ebene == null:
		if not an:
			return
		ebene = CanvasLayer.new()
		ebene.layer = 0
		add_child(ebene)
		var blau := ColorRect.new()
		blau.name = "Blau"
		blau.color = Color(0.03, 0.3, 0.48, 0.42)
		blau.set_anchors_preset(Control.PRESET_FULL_RECT)
		blau.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebene.add_child(blau)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		v.offset_left = -190
		v.offset_right = 190
		v.offset_top = -210
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebene.add_child(v)
		var l := Label.new()
		l.text = "Luft"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", main.font_bold)
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0.15, 0.25))
		v.add_child(l)
		balken = ProgressBar.new()
		balken.max_value = 1.0
		balken.step = 0.0
		balken.show_percentage = false
		balken.custom_minimum_size = Vector2(380, 24)
		for e in [["fill", Color(0.6, 0.9, 1.0)], ["background", Color(0, 0.1, 0.18, 0.8)]]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = e[1]
			sb.set_corner_radius_all(11)
			balken.add_theme_stylebox_override(e[0], sb)
		v.add_child(balken)
	ebene.visible = an


func _process(delta: float) -> void:
	if headless or node == null or not is_instance_valid(node):
		if taucht:
			_ende()
		return
	var lp = main.local_player
	if lp == null or lp.global_position.distance_to(ort()) > 60.0:
		return
	uhr += delta
	var fu: Array = insel.st("funde", [])
	for i in stuecke.size():
		stuecke[i].visible = not fu.any(func(x): return int(x) == i)
		stuecke[i].rotation.y = uhr * 0.8
	for k in fische.size():
		var a := uhr * (0.25 + 0.05 * (k % 4)) * (1.0 if k % 2 == 0 else -1.0) + k * 0.9
		var r := 6.0 + (k % 5) * 2.2
		var alt: Vector3 = fische[k].position
		fische[k].position = Vector3(cos(a) * r, 1.6 + (k % 6) * 0.8 + sin(uhr + k) * 0.3, sin(a) * r)
		var v: Vector3 = fische[k].position - alt
		fische[k].rotation.y = atan2(-v.x, -v.z) + sin(uhr * 9.0 + k) * 0.15
	for k in tang.size():
		tang[k].rotation.z = sin(uhr * 0.9 + k) * 0.12
	if taucht:
		_tauch_bild(delta, lp)


func _tauch_bild(delta: float, lp: Node3D) -> void:
	var unter: bool = main.get_viewport().get_camera_3d() != null and main.get_viewport().get_camera_3d().global_position.y < -0.5
	_anzeige(true)
	ebene.get_node("Blau").visible = unter
	balken.value = luft / luft_max()
	balken.modulate = Color(1, 0.55, 0.45) if luft < 6.0 and int(uhr * 4.0) % 2 == 0 else Color.WHITE
	blasen.position = lp.global_position - ort() + Vector3(-sin(lp.yaw), 1.1, -cos(lp.yaw))   # vor dem Mund, nicht in der Kamera
	blasen.emitting = lp.global_position.y < -1.4
	glucker -= delta
	if glucker <= 0.0 and blasen.emitting:
		glucker = 2.2
		main.play_sfx("z_tropf", lp.global_position, -8.0, 0.5)
	if steigt:
		ballon.scale = ballon.scale.lerp(Vector3.ONE * 1.25, minf(1.0, delta * 5.0))
	for i in stuecke.size():
		if stuecke[i].visible and lp.global_position.distance_to(stuecke[i].global_position) < 1.9 and Time.get_ticks_msec() - int(gefragt.get(i, -9999)) > 1500:
			gefragt[i] = Time.get_ticks_msec()
			req_fund.rpc_id(1, i)


# ================================================================ Schwimmen (player._local_move, nur der eigene Spieler)

## true = der Spieler ist im Wasser und wird hier bewegt
func schwimmt(p: CharacterBody3D, delta: float) -> bool:
	var im: bool = p.global_position.z < insel.ort.M.z + 100.0 and insel.fahrt.is_empty() and p.global_position.y < (-0.75 if not taucht else -0.3) and insel.ort.hier(p.global_position)
	if not im:
		if taucht:
			_ende()
		return false
	if not taucht:
		taucht = true
		steigt = false
		luft = luft_max()
		if p.riding:
			p.toggle_ride()
		main.play_sfx("platsch", p.global_position, 0.0)
		main.chips(p.global_position + Vector3(0, 0.6, 0), Color(0.8, 0.94, 1.0), 16)
	var oben: bool = p.global_position.y > -1.15
	if oben:
		luft = minf(luft_max(), luft + delta * 14.0)
	else:
		luft -= delta
	if luft <= 0.0 and not steigt:
		steigt = true
		luft = 0.0
		if ballon:
			ballon.visible = true
			ballon.scale = Vector3.ONE * 0.2
		main.play_sfx("pusten", null, 0.0, 1.2)
		main.notify_local("Die Luft ist alle. Dein Ballon bringt dich nach oben.")
	if steigt:
		p.velocity = p.velocity.lerp(Vector3(0, 4.2, 0), minf(1.0, delta * 3.0))
		p.collision_mask = 0             # nicht unter einem Balken hängen bleiben
		p.move_and_slide()
		p.collision_mask = 1
		if p.global_position.y > -0.7:
			_aufs_floss(p, FLOSS)
			main.notify_local("Geschafft! Mit einer besseren Luftpumpe bleibst du länger unten.")
	else:
		var ein := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p._playing() else Vector2.ZERO
		var b := Basis(Vector3.UP, 0.0 if p.mob else p.yaw) * Basis(Vector3.RIGHT, 0.0 if p.mob else p.pitch)
		var ziel := b * Vector3(ein.x, 0, ein.y) * (4.8 if Input.is_action_pressed("sprint") else 3.7)
		if p.mob and ziel.length() > 0.4:
			p.yaw = lerp_angle(p.yaw, atan2(-ziel.x, -ziel.z), minf(1.0, delta * 12.0))
		if Input.is_action_pressed("jump") and p._playing():
			ziel.y = 3.6
		elif p.mob:
			ziel.y = -1.6                # am Handy sinkt man von allein, Springen steigt auf
		p.velocity = p.velocity.lerp(ziel, minf(1.0, delta * 4.0))
		if p.global_position.y > -0.72 and p.velocity.y > 0.0:
			p.velocity.y = 0.0
		p.move_and_slide()
		var ab: Vector3 = p.global_position - ort()
		if Vector2(ab.x, ab.z).length() > WEIT:   # nicht ins offene Meer
			var rein := Vector3(ab.x, 0, ab.z).limit_length(WEIT)
			p.global_position = Vector3(ort().x + rein.x, p.global_position.y, ort().z + rein.z)
		p.global_position.y = maxf(p.global_position.y, insel.ort.TIEF + 0.02)
		if oben and Input.is_action_pressed("jump") or oben and ein != Vector2.ZERO:
			var z: Vector3 = p.global_position - floss()
			var land: Vector3 = main._flat(p.global_position) - insel.ort.M
			if maxf(absf(z.x), absf(z.z)) < 2.9:
				_aufs_floss(p, FLOSS)
			elif land.length() < insel.ort.R + 0.9:
				_aufs_floss(p, land.normalized() * (insel.ort.R - 1.2))
	p.pivot.position.y = 1.65 if p.first_person else 2.0
	p.pivot.rotation = Vector3(p.MOB_PITCH, 0, 0) if p.mob else Vector3(p.pitch, p.yaw, 0)
	return true


func _aufs_floss(p: CharacterBody3D, wo: Vector3) -> void:
	p.global_position = insel.ort.M + Vector3(wo.x, 0.45, wo.z)
	p.velocity = Vector3.ZERO
	main.play_sfx("spritz", p.global_position, -4.0)
	_ende()


func _ende() -> void:
	taucht = false
	steigt = false
	_anzeige(false)
	if is_instance_valid(blasen):
		blasen.emitting = false
	if is_instance_valid(ballon):
		ballon.visible = false


# ================================================================ Host

@rpc("any_peer", "call_local", "reliable")
func req_fund(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= FUNDE.size() or not insel.offen():
		return
	var p = main._player(main._sender())
	var da: Dictionary = insel.daten()
	if p == null or p.global_position.distance_to(ort() + ORTE[i]) > 5.0 or da.funde.any(func(x): return int(x) == i):
		return
	da.funde.append(i)
	var m: float = insel.geld(15.0)
	main._send_team(0, "%s hat etwas gefunden: %s! +%s Geld" % [p.player_name, tr(FUNDE[i]), main.fmt(m)])
	fund_fx.rpc(i)
	insel.ort._ziel_pruefen()
	insel.sync()


@rpc("authority", "call_local", "reliable")
func fund_fx(i: int) -> void:
	if headless:
		return
	main.play_sfx("sz_stern", ort() + ORTE[i], 2.0, 1.2)
	main.confetti_at(ort() + ORTE[i] + Vector3(0, 1, 0))


@rpc("any_peer", "call_local", "reliable")
func req_pumpe() -> void:
	if not multiplayer.is_server() or not insel.offen():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var da: Dictionary = insel.daten()
	var n := int(da.luft)
	if p == null or p.global_position.distance_to(floss()) > 8.0 or n >= LUFT_KOST.size():
		return
	if int(da.scheit) < LUFT_KOST[n]:
		main._tell(s, tr("Dafür braucht ihr %d Scheite. Ihr habt %d. Fäll Bäume hier auf der Insel." % [LUFT_KOST[n], int(da.scheit)]))
		return
	da.scheit = int(da.scheit) - LUFT_KOST[n]
	da.luft = n + 1
	main._send_team(0, "Bessere Luftpumpe! Jetzt reicht die Luft %d Sekunden." % int(LUFT[n + 1]))
	insel.sync()


# ================================================================ [E]

func ziel() -> Array:
	if taucht or node == null:
		return []
	var schild: Vector3 = floss() + Vector3(-1.5, 2.0, -1.05)
	if int(insel.st("luft")) < LUFT_KOST.size() and insel.d.schaut(schild, 3.4, 0.86):
		return ["c3", insel, "pumpe"]
	if insel.d.schaut(floss() + Vector3(1.0, 0.6, 0), 3.2, 0.45):
		return ["c3", insel, "tauchen"]
	return []


func satz(t: Array) -> String:
	if str(t[2]) == "tauchen":
		return "[E] Ins Wasser springen (Luft für %d Sekunden)" % int(luft_max())
	var n := clampi(int(insel.st("luft")), 0, LUFT_KOST.size() - 1)
	return "[E] Bessere Luftpumpe bauen (%d von %d Scheiten)" % [int(insel.st("scheit")), LUFT_KOST[n]]


func nutzen(t: Array) -> void:
	if str(t[2]) == "pumpe":
		req_pumpe.rpc_id(1)
	elif str(t[2]) == "tauchen":
		main.local_player.global_position = floss() + Vector3(3.4, -0.9, 0)
		main.local_player.velocity = Vector3(1.5, -2.5, 0)


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var da: Dictionary = insel.daten()
	lp.global_position = ort() + ORTE[0]
	req_fund(0)
	req_fund(0)
	req_fund(3)                          # zu weit weg
	if da.funde.size() != 1:
		f.append("wrack fund %s" % [da.funde])
	lp.global_position = floss()
	da.scheit = 6
	req_pumpe()
	req_pumpe()
	if int(da.luft) != 1 or int(da.scheit) != 0 or luft_max() != LUFT[1]:
		f.append("wrack pumpe %s" % [da])
	# Luft geht aus: der Ballon bringt ihn von ganz unten aufs Floß
	lp.global_position = ort() + Vector3(3, 0.5, 9)
	taucht = true
	luft = 0.05
	for k in 400:
		if not schwimmt(lp, 0.02):
			break
	if taucht or lp.global_position.distance_to(floss()) > 3.0:
		f.append("wrack ballon %s" % lp.global_position)
	for i in FUNDE.size():
		lp.global_position = ort() + ORTE[i]
		req_fund(i)
	if da.funde.size() != 8 or int(da.ziel) != 6:
		f.append("wrack alle %s" % [da])
	da.scheit = 30
	for i in 3:
		lp.global_position = insel.ort.M + insel.ort.FEUER[i] + Vector3(2, 0.5, 0)
		insel.ort.req("feuer", i)
	if int(da.ziel) != insel.ort.ZIELE.size():
		f.append("winterinsel ziele %s" % [da])
	return f


func posen(sp: Array) -> void:
	sp.append(["winter_floss", func():
		await insel.ort._pose(Vector3(43.0, 0.3, -1.0), FLOSS, 0.0)])
	sp.append(["winter_tauch", func():
		insel.daten().funde = []
		await insel.ort._pose(WRACK + Vector3(-9, 5.6, 12), WRACK, -0.25)
		taucht = true
		luft = 11.0
		main.local_player.global_position = ort() + Vector3(-9, 5.0, 12)
		await get_tree().create_timer(0.4).timeout])
	sp.append(["winter_tauch2", func():
		main.local_player.global_position = ort() + Vector3(-6, 1.0, 11)
		main.local_player.yaw = -0.5
		main.local_player.pitch = 0.05
		await get_tree().create_timer(0.4).timeout])
